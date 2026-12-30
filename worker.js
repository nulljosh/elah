// Only /story/* comes through here (see wrangler.toml). Static assets ignore Range requests, and without them
// Safari will not play a video and no browser can skip ahead in it.
export default {
  async fetch(request, env) {
    const range = /^bytes=(\d*)-(\d*)$/.exec(request.headers.get('Range') || '');
    const ask = new Request(request);
    ask.headers.delete('Range');
    const whole = await env.ASSETS.fetch(ask);
    const headers = new Headers(whole.headers);
    headers.set('Accept-Ranges', 'bytes');
    if (request.method !== 'GET' || whole.status !== 200 || !range || !(range[1] || range[2])) {
      return new Response(whole.body, { status: whole.status, headers });
    }
    const bytes = await whole.arrayBuffer(), size = bytes.byteLength;   // ponytail: whole file in memory, fine for a few MB; use R2 for the hour
    const from = range[1] ? +range[1] : Math.max(0, size - +range[2]);
    const to = range[1] && range[2] ? Math.min(+range[2], size - 1) : size - 1;
    if (from > to) return new Response(null, { status: 416, headers: { 'Content-Range': `bytes */${size}` } });
    headers.set('Content-Range', `bytes ${from}-${to}/${size}`);
    headers.set('Content-Length', String(to - from + 1));
    return new Response(bytes.slice(from, to + 1), { status: 206, headers });
  },
};
