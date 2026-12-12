enum PluginType {
  metadata,
  audioSource,
  lyrics;

  bool get isRequired => this != PluginType.lyrics;

  static Iterable<PluginType> get requiredTypes =>
      values.where((type) => type.isRequired);

  static PluginType? fromString(String value) {
    return switch (value.toLowerCase()) {
      'metadata' => PluginType.metadata,
      'audiosource' || 'audio_source' => PluginType.audioSource,
      'lyrics' => PluginType.lyrics,
      _ => null,
    };
  }
}
