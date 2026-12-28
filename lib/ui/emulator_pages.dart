part of 'app_model.dart';

/// Settings › Emulators: a row for each console, saying how far its setup is, and the console's own
/// page behind it ([Layer.emulator]) with every step: the emulator, its BIOS, and an emulator
/// installed on the computer to use instead. No page speaks of, or waits for, another console.
extension EmulatorPages on AppModel {
  /// Settings › Emulators, shown while Emulator games is on.
  PanelCategory _emulatorSettings() => PanelCategory(
    id: 'emulators',
    title: T.text('retroEmulators'),
    rows: [
      for (final platform in RetroPlatform.values)
        PanelRow(
          id: 'emulator-${platform.name}',
          title: platform.console,
          detail: emulatorStatus(platform),
          kind: ActionRow(() => openEmulator(platform)),
        ),
      PanelRow(
        id: 'retro-show-folders',
        title: T.text('retroShowFolders'),
        kind: ToggleRow(preferences.showRetroFolders, setShowRetroFolders),
      ),
    ],
  );

  /// The console's page, from Settings, a game that has no emulator yet or a game's settings; Back
  /// returns there.
  void openEmulator(RetroPlatform platform) {
    final from = spot;
    emulatorPage = platform;
    open(Layer.emulator);
    _emulatorReturn = from;
  }

  /// How far [platform]'s setup is, in a few words.
  String emulatorStatus(RetroPlatform platform) {
    final download = retroHostDownload;
    if (platform == RetroPlatform.ps1 && download.downloading && download.asking == null) {
      return _downloadingStatus('retroHostDownloading', download.progress);
    }
    if (platform == RetroPlatform.ps2 && (download.asking == download.ps2 || download.ps2.downloading)) {
      return _downloadingStatus('retroHostPs2Downloading', download.progress ?? download.ps2.progress);
    }
    if (playsInHost(platform)) {
      return biosModel(platform)?.bios.added == null
          ? T.format('emulatorNeedsBios', [platform.console])
          : T.text('emulatorReady');
    }
    return standaloneEmulator(platform) == null
        ? T.text('emulatorNotSetUp')
        : T.format('emulatorPlaysIn', [platform.emulator]);
  }

  String _downloadingStatus(String words, ToolkitProgress? progress) =>
      T.format(words, [((progress?.fraction ?? 0) * 100).floor()]);

  /// The BIOS step of [platform]; null for a console whose emulator here is not the launcher's own.
  RetroBiosModel? biosModel(RetroPlatform platform) => switch (platform) {
    RetroPlatform.ps1 => ps1Bios,
    RetroPlatform.ps2 => ps2Bios,
    RetroPlatform.ps3 => null,
  };

  List<PanelRow> _emulatorRows(RetroPlatform platform) {
    final chosen = standaloneEmulator(platform);
    return [
      ..._ownEmulatorRows(platform, chosen: chosen),
      PanelRow(
        id: 'retro-${platform.name}',
        title: chosen == null && _hasOwnEmulator(platform)
            ? T.format('emulatorUseInstead', [platform.emulator])
            : platform.emulator,
        detail: chosen ?? T.text('retroChooseExecutable'),
        kind: ActionRow(() => unawaited(chooseStandaloneEmulator(platform))),
      ),
      ..._removeEmulatorRows(platform),
    ];
  }

  /// The launcher's own emulator for [platform]: its setup, its BIOS and, where one on the computer
  /// was [chosen] too, which of the two plays.
  List<PanelRow> _ownEmulatorRows(RetroPlatform platform, {required String? chosen}) {
    final unchecked = retroHostUnchecked != null;
    final setUpBefore = _ownEmulatorSetUp(platform, chosen: chosen);
    final there = _ownEmulatorThere(platform);
    return [
      ...switch (platform) {
        RetroPlatform.ps1 => retroHostDownload.rows(uncheckedHost: unchecked, setUpBefore: setUpBefore),
        RetroPlatform.ps2 => retroHostDownload.ps2.rows(uncheckedHost: unchecked, setUpBefore: setUpBefore),
        RetroPlatform.ps3 => const <PanelRow>[],
      },
      if (unchecked && there)
        PanelRow(
          id: 'retro-host-unchecked',
          title: T.text('retroHostUnchecked'),
          kind: InfoRow(T.text('retroHostUncheckedDetail')),
        ),
      if (biosModel(platform) case final bios?
          when _hasOwnEmulator(platform) && (chosen == null || _ownEmulatorOn(platform)))
        bios.row(),
      if (there && (unchecked || chosen != null))
        PanelRow(
          id: 'emulator-choice',
          title: T.format('emulatorPlayGamesIn', [platform.console]),
          kind: ChoiceRow(
            [T.text('emulatorThisWindow'), platform.emulator],
            _ownEmulatorOn(platform) ? 0 : 1,
            (option) => _setOwnEmulator(platform, option == 0),
          ),
        ),
    ];
  }

  List<PanelRow> _removeEmulatorRows(RetroPlatform platform) {
    final unchecked = retroHostUnchecked != null;
    return switch (platform) {
      RetroPlatform.ps1 => retroHostDownload.removeRows(
        uncheckedHost: unchecked,
        setUpBefore: retroHostDownload.ps1SetUp,
      ),
      RetroPlatform.ps2 => retroHostDownload.ps2.removeRows(uncheckedHost: unchecked),
      RetroPlatform.ps3 => const [],
    };
  }

  /// Whether [platform]'s page shows the launcher's own emulator as set up, which another may have
  /// been [chosen] against since: PS1's is kept apart from the host, which can be there for PS2
  /// alone. Turned off with no other to play its games (Restore All), it is offered again.
  bool _ownEmulatorSetUp(RetroPlatform platform, {required String? chosen}) =>
      (_ownEmulatorOn(platform) || chosen != null) &&
      switch (platform) {
        RetroPlatform.ps1 => retroHostDownload.ps1SetUp,
        RetroPlatform.ps2 => true,
        RetroPlatform.ps3 => false,
      };

  /// Whether the launcher's own emulator for [platform] is on this computer: for PS1, the host set
  /// up from its page, or the unchecked host.
  bool _ownEmulatorThere(RetroPlatform platform) => switch (platform) {
    RetroPlatform.ps1 => retroHostUnchecked != null || retroHostDownload.ps1SetUp,
    RetroPlatform.ps2 => retroHostInstall?.ps2Core != null,
    RetroPlatform.ps3 => false,
  };

  /// Whether the launcher has, or can download, an emulator of its own for [platform].
  bool _hasOwnEmulator(RetroPlatform platform) =>
      _ownEmulatorThere(platform) ||
      (platform != RetroPlatform.ps3 && retroHostDownload.offered && retroHostUnchecked == null);

  bool _ownEmulatorOn(RetroPlatform platform) => switch (platform) {
    RetroPlatform.ps1 => preferences.retroHostPs1,
    RetroPlatform.ps2 => preferences.retroHostPs2,
    RetroPlatform.ps3 => false,
  };

  void _setOwnEmulator(RetroPlatform platform, bool on) {
    switch (platform) {
      case RetroPlatform.ps1:
        setRetroHostPs1(on);
      case RetroPlatform.ps2:
        setRetroHostPs2(on);
      case RetroPlatform.ps3:
        break;
    }
  }
}
