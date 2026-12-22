"""Trains a small language model from scratch on the King James text, then prints what it spits out.
Usage: pip install torch && python3 scripts/train_llm.py ["1 Samuel 17"] [steps]
An experiment only: nothing is saved and nothing goes into the app. It reads and writes one character at a time.
The last tenth of the text is held out, so a held-out loss that climbs means it is memorising."""
import json, sys
import torch
import torch.nn as nn
import torch.nn.functional as F

CONTEXT, WIDTH, HEADS, LAYERS, DROPOUT, BATCH = 256, 256, 4, 4, 0.1, 64
PROMPT = sys.argv[1] if len(sys.argv) > 1 else "1 Samuel 17"
STEPS = int(sys.argv[2]) if len(sys.argv) > 2 else 5000
DEVICE = "cuda" if torch.cuda.is_available() else "mps" if torch.backends.mps.is_available() else "cpu"

# Each chapter is its title, then one verse a line.
books = json.load(open("app/Sources/Resources/kjv.json", encoding="utf-8"))
text = "\n\n".join("\n".join([f"{b['name']} {n}", *verses]) for b in books for n, verses in enumerate(b["chapters"], 1))
chars = sorted(set(text))
IDX = {c: i for i, c in enumerate(chars)}
if not PROMPT or set(PROMPT) - set(chars):
    sys.exit("The prompt must be text made of characters the King James uses.")
data = torch.tensor([IDX[c] for c in text])
cut = len(data) * 9 // 10
train, held = data[:cut], data[cut:]

class Block(nn.Module):
    def __init__(self):
        super().__init__()
        self.norm1, self.norm2 = nn.LayerNorm(WIDTH), nn.LayerNorm(WIDTH)
        self.qkv, self.out = nn.Linear(WIDTH, 3 * WIDTH), nn.Linear(WIDTH, WIDTH)
        self.mlp = nn.Sequential(nn.Linear(WIDTH, 4 * WIDTH), nn.GELU(), nn.Linear(4 * WIDTH, WIDTH), nn.Dropout(DROPOUT))
        self.drop = nn.Dropout(DROPOUT)

    def forward(self, x):
        b, t, _ = x.shape
        q, k, v = self.qkv(self.norm1(x)).view(b, t, 3, HEADS, WIDTH // HEADS).permute(2, 0, 3, 1, 4)
        a = F.scaled_dot_product_attention(q, k, v, is_causal=True)
        x = x + self.drop(self.out(a.transpose(1, 2).reshape(b, t, WIDTH)))
        return x + self.mlp(self.norm2(x))

class Model(nn.Module):
    def __init__(self):
        super().__init__()
        self.chars, self.places = nn.Embedding(len(chars), WIDTH), nn.Embedding(CONTEXT, WIDTH)
        self.blocks = nn.Sequential(*[Block() for _ in range(LAYERS)])
        self.norm, self.head = nn.LayerNorm(WIDTH), nn.Linear(WIDTH, len(chars))

    def forward(self, x):
        return self.head(self.norm(self.blocks(self.chars(x) + self.places(torch.arange(x.shape[1], device=x.device)))))

def loss_on(source):
    at = torch.randint(len(source) - CONTEXT, (BATCH, 1)) + torch.arange(CONTEXT + 1)
    batch = source[at].to(DEVICE)
    return F.cross_entropy(model(batch[:, :-1]).flatten(0, 1), batch[:, 1:].flatten())

@torch.no_grad()
def held_loss():
    model.eval()
    loss = sum(loss_on(held).item() for _ in range(20)) / 20
    model.train()
    return loss

@torch.no_grad()
def spit(prompt, length=1000, temperature=0.8):
    model.eval()
    ids = torch.tensor([[IDX[c] for c in prompt]], device=DEVICE)
    for _ in range(length):
        odds = F.softmax(model(ids[:, -CONTEXT:])[:, -1] / temperature, dim=-1)
        ids = torch.cat([ids, torch.multinomial(odds, 1)], dim=1)
    return "".join(chars[i] for i in ids[0].tolist())

model = Model().to(DEVICE)
optimizer = torch.optim.AdamW(model.parameters(), lr=3e-4)
print(f"{len(text)} characters, {sum(p.numel() for p in model.parameters())} weights, on {DEVICE}")
for step in range(1, STEPS + 1):
    loss = loss_on(train)
    optimizer.zero_grad()
    loss.backward()
    optimizer.step()
    if step % 500 == 0 or step == STEPS:
        print(f"step {step}: loss {loss.item():.3f}, held out {held_loss():.3f}", flush=True)
print(spit(PROMPT))
