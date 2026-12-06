import Testing

/// Parent of every suite that calls Vision or CoreText: one at a time, so blocked
/// cooperative threads can't starve the system services those calls wait on.
@Suite(.serialized) enum VisionTests {}
