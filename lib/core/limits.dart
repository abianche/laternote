/// Longest letter body, in characters; the drift `body` check enforces it.
const maxMessageLength = 20000;

/// Largest attached image, in bytes, after it is scaled down when picked.
const maxImageBytes = 5 * 1024 * 1024;

/// Longest side of an attached image, in pixels; larger ones are scaled down.
const maxImageSide = 2048;

/// Longest place a letter was written in, in characters; the drift `place`
/// check enforces it.
const maxPlaceLength = 80;
