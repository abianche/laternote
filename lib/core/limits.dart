/// Longest letter body, in characters; the drift `body` check enforces it.
const maxMessageLength = 20000;

/// Largest attached image, in bytes, after it is scaled down when picked.
const maxImageBytes = 5 * 1024 * 1024;

/// Longest side of an attached image, in pixels; larger ones are scaled down.
const maxImageSide = 2048;

/// Longest voice message; recording stops by itself when it is reached.
const maxVoiceDuration = Duration(minutes: 2);

/// Largest voice message, in bytes. About twice what [maxVoiceDuration] takes
/// at the bit rate it is recorded at.
const maxAudioBytes = 2 * 1024 * 1024;

/// Longest place a letter was written in, in characters; the drift `place`
/// check enforces it.
const maxPlaceLength = 80;

/// Longest name a letter is given from, in characters; the drift `sender`
/// check enforces it.
const maxSenderLength = 40;

/// Longest "open when…" note of a letter sealed to open when the user
/// chooses, in characters; the drift `open_when` check enforces it.
const maxOpenWhenLength = 80;

/// Longest reply to an opened letter, in characters; the drift `reply` check
/// enforces it.
const maxReplyLength = 2000;

/// Longest name of a guest-book capsule, in characters; the drift
/// `capsule_name` check enforces it.
const maxCapsuleNameLength = 40;
