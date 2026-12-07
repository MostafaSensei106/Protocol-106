import 'package:flutter_scene/scene.dart';

final class SkeletalSample {
  const SkeletalSample(this.time, {this.weight = 1});
  final double time, weight;
}

/// A manually sampled layer. It never registers an automatic node player, so
/// scenePrePass cannot advance it again after procedural corrections/IK.
final class SkeletalClipLayer {
  SkeletalClipLayer(
    Node root,
    Iterable<Animation> animations, {
    required Set<String> bones,
  }) {
    final nodes = <String, Node>{};
    void walk(Node node) {
      if (nodes.containsKey(node.name)) {
        throw ArgumentError('Ambiguous animation node ${node.name}');
      }
      nodes[node.name] = node;
      for (final child in node.children) {
        walk(child);
      }
    }

    walk(root);
    for (final animation in animations) {
      final channels = animation.channels
          .where((c) => bones.contains(c.bindTarget.nodeName))
          .toList();
      if (channels.isEmpty) continue;
      for (final channel in channels) {
        final name = channel.bindTarget.nodeName;
        if (!nodes.containsKey(name)) {
          throw ArgumentError('Missing animation bone $name');
        }
      }
      if (_clips.containsKey(animation.name)) {
        throw ArgumentError('Duplicate clip ${animation.name}');
      }
      final filtered = Animation(name: animation.name, channels: channels);
      _clips[animation.name] = _player.createAnimationClip(filtered, root)
        ..weight = 0;
      _durations[animation.name] = filtered.endTime;
    }
  }
  final _player = AnimationPlayer();
  final _clips = <String, AnimationClip>{};
  final _durations = <String, double>{};
  Iterable<String> get names => _clips.keys;

  void sample(String? name, double normalizedTime, {double weight = 1}) {
    // Missing optional clips leave the caller's base pose intact.
    if (name == null) return;
    sampleBlend({name: SkeletalSample(normalizedTime, weight: weight)});
  }

  /// Engine-normalized blending over this layer's mask, without a frame clock.
  void sampleBlend(Map<String, SkeletalSample> samples) {
    for (final entry in samples.entries) {
      if (!_clips.containsKey(entry.key)) {
        throw ArgumentError('Unknown skeletal clip ${entry.key}');
      }
      if (!entry.value.time.isFinite || !entry.value.weight.isFinite) {
        throw ArgumentError('Non-finite clip sample');
      }
    }
    for (final clip in _clips.values) {
      clip
        ..pause()
        ..weight = 0;
    }
    for (final entry in samples.entries) {
      _clips[entry.key]!
        ..weight = entry.value.weight
        ..seek(entry.value.time.clamp(0.0, 1.0) * _durations[entry.key]!);
    }
    _player.update(0);
  }
}
