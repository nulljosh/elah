import Foundation

/// One verse a day, the same for everyone. Shared by the app and the watch.
enum DailyVerse {
    static let refs = [
        "1 Samuel 17:45", "1 Samuel 17:47", "1 Samuel 16:7", "Psalms 23:1", "Psalms 46:1", "Psalms 46:10", "Psalms 27:1",
        "Psalms 119:105", "Psalms 121:1", "Psalms 91:1", "Psalms 34:8", "Psalms 37:4", "Psalms 139:14", "Psalms 118:24",
        "Proverbs 3:5", "Proverbs 3:6", "Proverbs 16:3", "Proverbs 18:10", "Isaiah 40:31", "Isaiah 41:10", "Isaiah 26:3",
        "Isaiah 43:2", "Jeremiah 29:11", "Lamentations 3:22", "Lamentations 3:23", "Joshua 1:9", "Deuteronomy 31:6",
        "Micah 6:8", "Zephaniah 3:17", "Nahum 1:7", "Matthew 5:9", "Matthew 6:33", "Matthew 6:34", "Matthew 11:28",
        "Matthew 19:26", "Mark 10:27", "Luke 1:37", "John 1:5", "John 3:16", "John 8:12", "John 14:6", "John 14:27",
        "John 15:13", "John 16:33", "Romans 5:8", "Romans 8:28", "Romans 8:38", "Romans 12:2", "Romans 12:12",
        "Romans 15:13", "1 Corinthians 13:4", "1 Corinthians 16:14", "2 Corinthians 5:7", "2 Corinthians 12:9",
        "Galatians 6:9", "Ephesians 2:8", "Philippians 4:6", "Philippians 4:7", "Philippians 4:13", "Colossians 3:23",
        "2 Timothy 1:7", "Hebrews 11:1", "Hebrews 13:8", "James 1:5", "1 Peter 5:7", "1 John 4:18", "1 John 4:19",
    ]

    static func ofTheDay(_ date: Date = .now) -> String {
        refs[(Calendar.current.ordinality(of: .day, in: .era, for: date) ?? 0) % refs.count]
    }
}
