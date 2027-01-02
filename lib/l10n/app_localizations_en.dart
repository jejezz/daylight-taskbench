// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get aboutTooltip => 'About';

  @override
  String aboutVersion(String version, String build) {
    return 'Version $version (build $build)';
  }

  @override
  String get aboutOpenSourceLicenses => 'Open Source Licenses';

  @override
  String get aboutRepository => 'GitHub';

  @override
  String get commonClose => 'Close';

  @override
  String get coverBack => 'Back to workbench (Esc)';

  @override
  String aboutMenuItem(String appName) {
    return 'About $appName';
  }

  @override
  String get themeMenuTooltip => 'Theme';

  @override
  String get themeSystem => 'Follow System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get languageMenuTooltip => 'Language';

  @override
  String get languageSystem => 'System / 시스템 설정 따르기';

  @override
  String get languageSystemShort => 'System';

  @override
  String get settingsTooltip => 'Settings';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsMode => 'Mode';

  @override
  String get settingsModeSystem => 'System';

  @override
  String get settingsPalette => 'Color scheme';

  @override
  String get settingsPaletteSaturn => 'Saturn';

  @override
  String get settingsPaletteTeal => 'Teal';

  @override
  String get settingsPaletteAmber => 'Amber';

  @override
  String get settingsPaletteRose => 'Rose';

  @override
  String get settingsPaletteSlate => 'Slate';

  @override
  String get settingsPaletteHighContrast => 'High contrast';

  @override
  String get aboutTagline =>
      'A workbench for building and running Flutter apps on GitHub';

  @override
  String get aboutDescription =>
      'A docked desktop workbench that sits beside your editor. It works on one folder and combines Git/GitHub tools (Git & GitHub) with build-and-install on real Flutter devices (Flutter Runner) in a single window.';

  @override
  String get homeEmptyTitle => 'Drop a repository folder to get started';

  @override
  String get homeEmptyAction => 'Open folder';

  @override
  String get updateCheckMenuItem => 'Check for Updates';

  @override
  String get updateChecking => 'Checking for updates…';

  @override
  String get updateAvailableTitle => 'A new version is available';

  @override
  String updateAvailableBody(String appName, String current, String latest) {
    return '$appName $latest is available. You have $current.';
  }

  @override
  String get updateReleaseNotes => 'What\'s new';

  @override
  String updateMoreChanges(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'and $count more',
      one: 'and 1 more',
    );
    return '$_temp0';
  }

  @override
  String get updateViewReleaseNotes => 'Release notes';

  @override
  String get updateNow => 'Update now';

  @override
  String get updateLater => 'Later';

  @override
  String get updateSkipVersion => 'Skip this version';

  @override
  String get updateDownloading => 'Downloading…';

  @override
  String get updateVerifying => 'Verifying the file…';

  @override
  String updateDownloadProgress(String received, String total) {
    return '$received / $total';
  }

  @override
  String get updateCancel => 'Cancel';

  @override
  String get updateFailedTitle => 'Couldn\'t update';

  @override
  String get updateCheckFailedTitle => 'Couldn\'t check for updates';

  @override
  String get updateErrorNetwork =>
      'Couldn\'t reach the update server. Check your internet connection and try again.';

  @override
  String get updateErrorChecksum =>
      'The downloaded file didn\'t pass verification, so it was not installed. Please try again later.';

  @override
  String get updateErrorInstall => 'Couldn\'t start the installation.';

  @override
  String get updateErrorGeneric =>
      'The update server sent an unexpected response. Please try again later.';

  @override
  String get updateUpToDateTitle => 'You\'re up to date';

  @override
  String updateUpToDateBody(String version) {
    return 'You\'re using version $version.';
  }

  @override
  String get updateUnavailableTitle => 'Install it manually';

  @override
  String updateUnavailableBody(String latest) {
    return 'Version $latest is available, but the app can\'t install it automatically. Please download it from the release page.';
  }

  @override
  String get updateOpenReleasePage => 'Open release page';

  @override
  String get updateBrowserDownloadTitle => 'Downloading in your browser';

  @override
  String updateBrowserDownloadBody(String appName) {
    return 'Your browser is downloading the new version. Open the DMG and drag $appName to the Applications folder. If it\'s running, quit it first and replace the old copy.';
  }

  @override
  String get updateMacosOpenedTitle => 'The installer window is open';

  @override
  String updateMacosOpenedBody(String appName) {
    return 'In the window that opened, drag $appName to the Applications folder. If it\'s running, quit it first and replace the old copy.';
  }

  @override
  String get updateWindowsInstallTitle => 'The installer is open';

  @override
  String updateWindowsInstallBody(String appName) {
    return '$appName must quit before it can be updated. Follow the installer\'s instructions.';
  }

  @override
  String updateQuitApp(String appName) {
    return 'Quit $appName';
  }

  @override
  String get updateLinuxInstallTitle => 'Ready to install';

  @override
  String updateLinuxInstallBody(String appName) {
    return '$appName will quit and install the update, then start again automatically.';
  }

  @override
  String get updateQuitAndInstall => 'Quit and install';

  @override
  String get updateBusyTitle => 'Can\'t update right now';

  @override
  String get updateBusyBody =>
      'A task is in progress. Please try again when it has finished.';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Check again';

  @override
  String get startTitle => 'Open a repository to get started';

  @override
  String get startDropHint =>
      'You can also drop a folder here. For a non-repository folder we offer git init.';

  @override
  String get startRecent => 'Recent repositories';

  @override
  String get startRemoveRecent => 'Remove from list';

  @override
  String startNotARepository(String path) {
    return '\"$path\" is not a git repository.';
  }

  @override
  String startNotFound(String path) {
    return 'Folder \"$path\" was not found.';
  }

  @override
  String get startInitRepository => 'Create a repository with git init';

  @override
  String get startOpening => 'Opening repository…';

  @override
  String get dropOverlayTitle => 'Drop to open the repository';

  @override
  String get dropMultiple => 'Only the first of several folders was opened';

  @override
  String get dropFilesOnly => 'Please drop a folder';

  @override
  String get homeTooltip => 'Back to start screen';

  @override
  String get homeBusyBody =>
      'Going back to the start screen stops the work in progress.';

  @override
  String get homeStopAndGo => 'Stop and go back';

  @override
  String get dropBusyTitle => 'Work is in progress';

  @override
  String get dropBusyBody =>
      'Opening another repository stops the work in progress.';

  @override
  String get dropStopAndOpen => 'Stop and open';

  @override
  String dropSelectedDir(String name) {
    return 'Selected folder changed to \"$name\"';
  }

  @override
  String get workspaceOpenFolder => 'Open another folder…';

  @override
  String get workspaceCloseRepo => 'Close repository';

  @override
  String get workspaceRecent => 'Recent repositories';

  @override
  String get refreshTooltip => 'Refresh';

  @override
  String get refreshDone => 'Refreshed';

  @override
  String get refreshDoneRemote => 'Refreshed, including the remote';

  @override
  String branchReturnTooltip(String branch) {
    return 'Back to $branch';
  }

  @override
  String branchChipTooltip(String branch) {
    return 'Branch $branch';
  }

  @override
  String get branchDetached => 'Detached HEAD';

  @override
  String get branchNoUpstream => 'Not on remote';

  @override
  String stateMerging(int count) {
    return 'Merging · $count conflicts';
  }

  @override
  String stateRebasing(int count) {
    return 'Rebasing · $count conflicts';
  }

  @override
  String get stateOperation => 'Operation in progress';

  @override
  String stateChanges(int count) {
    return '$count changes';
  }

  @override
  String get stateUpToDate => 'Up to date';

  @override
  String get editorOpenNoEditor =>
      'No editor found. Install VS Code or set an editor command in Settings.';

  @override
  String get editorOpenFailed => 'Could not open the editor';

  @override
  String get dockBranchTitle => 'Git & GitHub';

  @override
  String get dockFluttyTitle => 'Flutter Runner';

  @override
  String get dockRunTitle => 'Run';

  @override
  String get dockPlaceholderBranch =>
      'Git and GitHub tools arrive in this card (step 3).';

  @override
  String get dockPlaceholderFlutty =>
      'Real-device build and install arrive in this card (step 4).';

  @override
  String get dockGradleTitle => 'Gradle Runner';

  @override
  String get grShapeAndroid => 'Android app';

  @override
  String get grShapeJvm => 'JVM project';

  @override
  String get grModules => 'Modules';

  @override
  String get grModuleAndroidApp => 'Android app';

  @override
  String get grModuleAndroidLib => 'Android library';

  @override
  String get grModuleJvmApp => 'Runnable';

  @override
  String get grModuleSpring => 'Spring Boot';

  @override
  String get grModuleOther => 'Module';

  @override
  String get grWrapperFound => 'Gradle wrapper';

  @override
  String get grWrapperMissing => 'No Gradle wrapper';

  @override
  String get grNoModules =>
      'No modules found. The build files may use a layout this app can\'t read yet.';

  @override
  String grReadFailed(String reason) {
    return 'Couldn\'t read the Gradle files: $reason';
  }

  @override
  String get grTabRun => 'Run';

  @override
  String get grTabDevices => 'Devices';

  @override
  String get grTabLog => 'Log';

  @override
  String get grModuleLabel => 'Module';

  @override
  String get grVariantLabel => 'Variant';

  @override
  String get grActionLabel => 'Action';

  @override
  String get grActionInstallRun => 'Install & run';

  @override
  String get grActionInstall => 'Install';

  @override
  String get grActionAssemble => 'Build APK';

  @override
  String get grActionBundle => 'Build bundle (AAB)';

  @override
  String get grActionTest => 'Test';

  @override
  String get grActionLint => 'Lint';

  @override
  String get grActionClean => 'Clean';

  @override
  String get grActionBuild => 'Build';

  @override
  String get grActionCheck => 'Check';

  @override
  String get grActionRun => 'Run';

  @override
  String get grActionBootRun => 'Run (Spring Boot)';

  @override
  String get grActionTask => 'Other task…';

  @override
  String get grActionTaskShort => 'Other…';

  @override
  String get grOptionsTitle => 'Options';

  @override
  String get grOptOffline => 'Offline (--offline)';

  @override
  String get grOptStacktrace => 'Stack traces (--stacktrace)';

  @override
  String get grOptNoDaemon => 'No daemon (--no-daemon)';

  @override
  String get grOptContinue => 'Keep going after failures (--continue)';

  @override
  String get grExtraArgs => 'Extra arguments';

  @override
  String get grCommandsTitle => 'Commands to run';

  @override
  String get grStart => 'Start';

  @override
  String get grStop => 'Stop';

  @override
  String get grCancel => 'Cancel';

  @override
  String get grStepGradle => 'Gradle';

  @override
  String get grStepLaunch => 'Open the app';

  @override
  String get grLoadVariants => 'Load exact variants';

  @override
  String get grLoadVariantsHint =>
      'Runs Gradle once to list the variants. The first run can take minutes.';

  @override
  String get grLoadingVariants => 'Loading variants…';

  @override
  String get grTaskField => 'Task name(s)';

  @override
  String get grLoadTasks => 'Load task list';

  @override
  String get grLoadingTasks => 'Loading tasks…';

  @override
  String get grTaskSearch => 'Search tasks';

  @override
  String get grTaskNone =>
      'No task list yet. Load it, or type a task name above.';

  @override
  String get grStopDaemons => 'Stop Gradle daemons';

  @override
  String get grStopDaemonsHint =>
      'Stopping a run only ends this command. The Gradle daemon keeps running in the background until you stop it here.';

  @override
  String get grOpenOutput => 'Show output folder';

  @override
  String get grBlockNoModule => 'No runnable module was found in this project.';

  @override
  String get grBlockNoVariant => 'Pick a variant.';

  @override
  String get grBlockNoTask => 'Enter a task name.';

  @override
  String get grBlockNoDevice =>
      'Connect a device or start an emulator, then refresh the list.';

  @override
  String get grBlockUnauthorized =>
      'Allow USB debugging on the device, then refresh the list.';

  @override
  String get grLaunchSkipped =>
      'The app will be installed but not opened: its package name could not be read from the build file.';

  @override
  String get grHintSdkLocation =>
      'Gradle can\'t find the Android SDK. Set ANDROID_HOME or sdk.dir in local.properties.';

  @override
  String get grHintLicenses =>
      'Some Android SDK licenses haven\'t been accepted. Run: sdkmanager --licenses';

  @override
  String get grHintJdk =>
      'This project needs a different JDK version than the one Gradle is using. Check JAVA_HOME.';

  @override
  String get grHintResolve =>
      'Gradle couldn\'t download a dependency. Check your network, or try again without --offline.';

  @override
  String get grHintKeystore =>
      'The signing keystore file wasn\'t found. Check the signing config for this build type.';

  @override
  String get grHintNoDevice => 'No device is connected.';

  @override
  String grBranchChangedWhileRunning(String branch) {
    return 'The branch changed to $branch while this was running. The result may mix both branches.';
  }

  @override
  String grHintInstallFailed(String code) {
    return 'The device refused the install ($code).';
  }

  @override
  String grHintMissingCommand(String name) {
    return 'Couldn\'t find “$name”. See Checkup for how to install it.';
  }

  @override
  String get grTabDoctor => 'Doctor';

  @override
  String get grDoctorRun => 'Check again';

  @override
  String get grDoctorRunning => 'Checking…';

  @override
  String get grDoctorNever => 'Not checked yet';

  @override
  String grDoctorCollected(String time) {
    return 'Checked at $time';
  }

  @override
  String get grDoctorStale =>
      'The branch changed since this check. Check again.';

  @override
  String get grDoctorAllGood => 'Everything looks good.';

  @override
  String get grToolPathsOpen => 'Choose tool paths…';

  @override
  String get grDoctorOpen => 'Open Doctor';

  @override
  String grCheckProjectOk(String count) {
    return 'Build files read ($count modules)';
  }

  @override
  String get grCheckProjectWarn => 'No modules found in the build files';

  @override
  String grCheckProjectFail(String reason) {
    return 'Couldn\'t read the build files: $reason';
  }

  @override
  String get grCheckWrapperOk => 'Gradle wrapper found';

  @override
  String grCheckWrapperWarn(String gradle) {
    return 'No Gradle wrapper. Using the gradle at $gradle';
  }

  @override
  String get grCheckWrapperFail => 'No Gradle wrapper, and no gradle on PATH';

  @override
  String grCheckJdkOk(String version, String source) {
    return 'JDK $version (from $source)';
  }

  @override
  String grCheckJdkOld(String version, String required, String agp) {
    return 'JDK $version is older than the JDK $required that Android Gradle plugin $agp needs (a rough hint)';
  }

  @override
  String get grCheckJdkFail => 'No JDK found';

  @override
  String grCheckSdkOk(String dir, String source) {
    return 'Android SDK: $dir ($source)';
  }

  @override
  String get grCheckSdkFail => 'Android SDK not found';

  @override
  String get grCheckPlatformOk => 'SDK platform and build tools are installed';

  @override
  String grCheckPlatformOkApi(String api) {
    return 'SDK platform android-$api and build tools are installed';
  }

  @override
  String grCheckPlatformFail(String api) {
    return 'SDK platform android-$api is missing';
  }

  @override
  String get grCheckPlatformWarn => 'No build tools are installed in the SDK';

  @override
  String get grCheckLicensesOk => 'SDK licenses accepted';

  @override
  String get grCheckLicensesWarn => 'SDK licenses may not be accepted yet';

  @override
  String grCheckAdbOk(String version) {
    return 'adb $version';
  }

  @override
  String grCheckAdbWarn(String path) {
    return 'adb is in the SDK but not on PATH ($path)';
  }

  @override
  String get grCheckAdbFail => 'adb not found';

  @override
  String get grCheckSigningOk => 'Release signing is configured';

  @override
  String get grCheckSigningWarn =>
      'No signing config found for the release build';

  @override
  String get grCheckSigningFail => 'The signing keystore file was not found';

  @override
  String get grStepsJdkFail =>
      '1. Install a JDK (17 or newer).\n2. Set JAVA_HOME, or choose java under Tool paths.\n3. Press Check again.';

  @override
  String get grStepsJdkOld =>
      'Point JAVA_HOME, or org.gradle.java.home in gradle.properties, at a newer JDK. Then check again.';

  @override
  String get grStepsSdkFail =>
      '1. Install the Android SDK (Android Studio does this for you).\n2. Set ANDROID_HOME, or add sdk.dir=<path> to local.properties.\n3. Press Check again.';

  @override
  String grStepsPlatformFail(String api) {
    return 'sdkmanager \"platforms;android-$api\"';
  }

  @override
  String get grStepsPlatformWarn => 'sdkmanager \"build-tools;34.0.0\"';

  @override
  String get grStepsLicenses => 'sdkmanager --licenses';

  @override
  String get grStepsAdb =>
      'Install the Android SDK Platform-Tools and add them to PATH, or choose adb under Tool paths.';

  @override
  String get grStepsWrapper =>
      'Run `gradle wrapper` in the project folder, or install Gradle.';

  @override
  String get grStepsSigning =>
      'Add a signingConfigs block and use it in the release build type, or point storeFile at an existing keystore.';

  @override
  String grSummaryRunning(String action) {
    return '$action…';
  }

  @override
  String grSummaryFailed(String action) {
    return '$action failed';
  }

  @override
  String grSummaryDone(String action) {
    return '$action done';
  }

  @override
  String get dockNoProject => 'No project to run';

  @override
  String get dockNoProjectBody =>
      'No Flutter, Gradle, Avalonia or Node project was found in this folder or the folders directly below it. Pick another folder.';

  @override
  String dockProjects(int count) {
    return '$count projects';
  }

  @override
  String dockLastChange(String text) {
    return 'Last change: $text';
  }

  @override
  String dockChangeBranch(String from, String to) {
    return 'Branch $from → $to';
  }

  @override
  String get dockChangeCommit => 'Commit moved';

  @override
  String get dockChangeOperation => 'Merge/rebase state changed';

  @override
  String get dockNone => 'none';

  @override
  String get settingsSectionLanguage => 'Language';

  @override
  String get settingsFontSize => 'Text size';

  @override
  String get fontScaleSmall => 'Small';

  @override
  String get fontScaleNormal => 'Normal';

  @override
  String get fontScaleLarge => 'Large';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsStateTint => 'State-tinted background';

  @override
  String get settingsStateTintHelp =>
      'The background tint changes softly with building, failure and success.';

  @override
  String summaryPush(int count) {
    return 'Push ↑$count ready';
  }

  @override
  String summaryPull(int count) {
    return 'Pull ↓$count needed';
  }

  @override
  String get settingsSectionTools => 'Tools';

  @override
  String get toolsAfterInstall =>
      'When the install finishes, press \"Check again\". If it is still not found, restart the app.';

  @override
  String get fdBetaOpenTools => 'Install or locate tools';

  @override
  String get toolsInstallGuide => 'How to install';

  @override
  String get toolsIntro =>
      'Locations of the external tools this app runs. Leave empty to search PATH; set a path to use that file.';

  @override
  String toolsFound(String path) {
    return 'Found: $path';
  }

  @override
  String get toolsNotFound => 'Not found';

  @override
  String get toolsCustom => 'Custom';

  @override
  String get toolsBrowse => 'Browse…';

  @override
  String get toolsClear => 'Clear';

  @override
  String get toolsPathHint => 'Path to the executable';

  @override
  String get bdAboutTagline => 'A desktop companion for Git and the GitHub CLI';

  @override
  String get bdAboutDescription =>
      'Dock it beside your editor and handle branches, tags, merges, pull/push, remotes and releases with buttons that show the exact git and gh commands they run.';

  @override
  String get bdHomeEmptyTitle => 'Choose a repository to get started';

  @override
  String get bdHomeEmptyAction => 'Open repository';

  @override
  String get bdAppBarRefresh => 'Refresh';

  @override
  String get bdAppBarPin => 'Keep on top';

  @override
  String get bdAppBarUnpin => 'Stop keeping on top';

  @override
  String get bdMenuOpenFolder => 'Open another folder…';

  @override
  String get bdMenuEditor => 'Editor for opening files…';

  @override
  String get bdMenuEnvironment => 'Check git and gh';

  @override
  String get bdMenuCloseRepo => 'Close repository';

  @override
  String get bdHostOther => 'Other git server';

  @override
  String get bdCommonCopy => 'Copy';

  @override
  String get bdCommonCopied => 'Copied';

  @override
  String get bdCommonMore => 'More';

  @override
  String get bdCommonSave => 'Save';

  @override
  String get bdCommandPreviewLabel => 'Command to run';

  @override
  String get bdStartDropHint =>
      'You can also drop a git repository folder on this window.';

  @override
  String get bdStartRemoveRecent => 'Remove from list';

  @override
  String bdStartNotARepository(String path) {
    return 'This folder isn\'t a git repository: $path';
  }

  @override
  String bdStartNotFound(String path) {
    return 'Folder not found: $path';
  }

  @override
  String get bdEnvTitle => 'git and GitHub CLI';

  @override
  String get bdEnvGitRequired =>
      'Daylight Taskbench runs the git installed on your computer. Install git first.';

  @override
  String get bdEnvGitOnlyNote =>
      'Branches, pull and push work without gh. Publishing to GitHub, pull requests and releases need gh and a login.';

  @override
  String bdEnvVersion(String version) {
    return 'Version $version';
  }

  @override
  String get bdEnvNotInstalled => 'Not installed, or not found';

  @override
  String get bdEnvLogin => 'GitHub login';

  @override
  String bdEnvLoggedInAs(String login) {
    return 'Logged in as $login';
  }

  @override
  String get bdEnvNotLoggedIn => 'Not logged in. Run this in a terminal.';

  @override
  String get bdEnvRecheck => 'Check again';

  @override
  String get bdEnvGhMissing =>
      'Needs the GitHub CLI (gh), which isn\'t installed. See Check git and gh in the menu.';

  @override
  String get bdEnvGhLoggedOut =>
      'Log in to gh first: run gh auth login in a terminal.';

  @override
  String get bdHeaderOpenFolder => 'Open this folder in the editor';

  @override
  String get bdVscodeMissingTitle => 'VS Code not found';

  @override
  String get bdVscodeMissingMessage =>
      'Install VS Code to open the folder where the current branch is checked out with this button. To use another editor, enter its command (cursor, zed, …) under ‘Editor for opening files…’ in the repository menu.';

  @override
  String get bdVscodeDownload => 'Get VS Code';

  @override
  String get bdHeaderBranchTooltip => 'Show branches';

  @override
  String get bdHeaderDetached => 'Detached HEAD';

  @override
  String get bdHeaderNoUpstream => 'Not on remote';

  @override
  String get bdHeaderNoUpstreamTooltip =>
      'This branch isn\'t on the remote yet. Publish it to push it there.';

  @override
  String bdHeaderAheadTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits',
      one: '1 commit',
    );
    return '$_temp0 not on the remote yet';
  }

  @override
  String bdHeaderBehindTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count remote commits',
      one: '1 remote commit',
    );
    return '$_temp0 you don\'t have yet';
  }

  @override
  String bdHeaderChanges(int count) {
    return '$count changed';
  }

  @override
  String get bdHeaderUpToDate => 'Up to date';

  @override
  String get bdHeaderNoCommits => 'No commits yet';

  @override
  String bdHeaderMerging(int count) {
    return 'Merging · $count conflicts';
  }

  @override
  String bdHeaderRebasing(int count) {
    return 'Rebasing · $count conflicts';
  }

  @override
  String get bdHeaderFetch => 'Fetch';

  @override
  String get bdHeaderPull => 'Pull';

  @override
  String get bdHeaderPush => 'Push';

  @override
  String get bdHeaderPublish => 'Publish';

  @override
  String get bdPullModeTooltip => 'Pull method';

  @override
  String get bdPullModeTitle => 'How to pull';

  @override
  String get bdPullModeMerge => 'Merge (default)';

  @override
  String get bdPullModeMergeWhen =>
      'If both sides have new commits, joins them with a merge commit. The safest choice.';

  @override
  String get bdPullModeRebase => 'Rebase';

  @override
  String get bdPullModeRebaseWhen =>
      'Moves your commits on top of the new ones to keep history in one line.';

  @override
  String get bdPullModeFastForward => 'Fast-forward only';

  @override
  String get bdPullModeFastForwardWhen =>
      'Only pulls when you have no commits of your own; stops and tells you if history has split.';

  @override
  String get bdOperationAbort => 'Abort';

  @override
  String get bdOperationContinue => 'Continue';

  @override
  String get bdOperationContinueBlocked => 'Resolve every conflict to continue';

  @override
  String get bdOperationAbortTitle => 'Abort the operation in progress?';

  @override
  String get bdOperationAbortMergeMessage =>
      'Goes back to before the merge started. Any conflict resolutions you\'ve made are lost.';

  @override
  String get bdOperationAbortRebaseMessage =>
      'Goes back to before the rebase started. Any conflict resolutions you\'ve made are lost.';

  @override
  String bdBannerConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files have',
      one: '1 file has',
    );
    return '$_temp0 conflicts to resolve';
  }

  @override
  String bdBannerPull(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new commits',
      one: '1 new commit',
    );
    return '$_temp0 on the remote';
  }

  @override
  String get bdBannerPublish => 'This branch isn\'t on the remote yet';

  @override
  String bdBannerPush(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits aren\'t',
      one: '1 commit isn\'t',
    );
    return '$_temp0 on the remote yet';
  }

  @override
  String get bdBannerNoRemote => 'This repository isn\'t on GitHub yet';

  @override
  String get bdBannerShow => 'Show';

  @override
  String bdBannerNotGitHub(String host) {
    return 'This is a $host repository. Branches, pull and push all work; pull requests, releases and Actions need a GitHub repository.';
  }

  @override
  String get bdTabChanges => 'Changes';

  @override
  String get bdTabBranches => 'Branches';

  @override
  String get bdTabRemotes => 'Remotes';

  @override
  String get bdChangesMessageHint => 'Commit message';

  @override
  String get bdChangesPrefixTooltip => 'Commit type prefix';

  @override
  String bdChangesFirstLineLong(int length) {
    return 'The first line is $length characters. Keep it under 72 so it isn\'t cut off in lists.';
  }

  @override
  String bdChangesCommitStaged(int count) {
    return 'Commit ($count staged)';
  }

  @override
  String get bdChangesCommitAll => 'Stage all and commit';

  @override
  String get bdChangesConflicts => 'Conflicts';

  @override
  String get bdChangesStaged => 'Staged';

  @override
  String get bdChangesUnstaged => 'Changed';

  @override
  String get bdChangesUntracked => 'Untracked';

  @override
  String get bdChangesStageAll => 'Stage all';

  @override
  String get bdChangesUnstageAll => 'Unstage all';

  @override
  String get bdChangesStage => 'Stage';

  @override
  String get bdChangesUnstage => 'Unstage';

  @override
  String get bdChangesOpenInEditor => 'Open in editor';

  @override
  String get bdChangesMarkResolved => 'Mark resolved';

  @override
  String get bdChangesCleanTitle => 'Nothing to commit';

  @override
  String get bdChangesCleanMessage =>
      'Save a file in your editor and it shows up here.';

  @override
  String get bdBranchesTitle => 'Branches';

  @override
  String get bdBranchesNew => 'New branch';

  @override
  String get bdBranchesCreate => 'Create';

  @override
  String get bdBranchesSearchHint => 'Find a branch';

  @override
  String get bdBranchesLocal => 'Local';

  @override
  String get bdBranchesRemote => 'Remote';

  @override
  String get bdBranchesSwitch => 'Switch to';

  @override
  String get bdBranchesRename => 'Rename';

  @override
  String get bdBranchesDelete => 'Delete';

  @override
  String get bdBranchesDeleteRemote => 'Delete from remote';

  @override
  String get bdBranchesUpstreamGone => 'Gone on remote';

  @override
  String get bdBranchesUnbornTitle => 'No commits yet';

  @override
  String get bdBranchesUnbornMessage =>
      'Make the first commit, then you can create branches.';

  @override
  String get bdBranchesForceDeleteTitle => 'This branch isn\'t merged';

  @override
  String bdBranchesForceDeleteMessage(String name) {
    return '$name has commits that aren\'t merged into another branch. Deleting it makes them hard to find.';
  }

  @override
  String get bdBranchesDeleteRemoteTitle => 'Delete the remote branch?';

  @override
  String bdBranchesDeleteRemoteMessage(String branch, String target) {
    return 'Deletes $branch from $target. Nobody else can fetch it after this.';
  }

  @override
  String get bdBranchNameLabel => 'Branch name';

  @override
  String get bdBranchNameExists => 'A branch with this name already exists';

  @override
  String get bdBranchNameEmpty => 'Enter a name';

  @override
  String get bdBranchNameInvalidCharacter =>
      'Spaces and ~ ^ : ? * [ \\ aren\'t allowed';

  @override
  String get bdBranchNameStartsWithDash => 'Can\'t start with -';

  @override
  String get bdBranchNameInvalidSequence =>
      'Can\'t contain .. or //, a part starting with ., or a part ending in .lock';

  @override
  String get bdBranchNameInvalidEdge =>
      'Can\'t start with / or end with / or .';

  @override
  String get bdBranchBaseLabel => 'Start from';

  @override
  String bdBranchBaseCurrent(String name) {
    return 'Current branch ($name)';
  }

  @override
  String get bdBranchSwitchAfter => 'Switch to it after creating';

  @override
  String bdBranchRenameUpstreamNote(String upstream) {
    return '$upstream on the remote keeps its old name. Publish again under the new name.';
  }

  @override
  String get bdRemotesTitle => 'Remotes';

  @override
  String get bdRemotesAdd => 'Add remote';

  @override
  String get bdRemotesRename => 'Rename';

  @override
  String get bdRemotesSetUrl => 'Change URL';

  @override
  String get bdRemotesRemove => 'Remove remote';

  @override
  String get bdRemotesRemoveTitle => 'Remove this remote?';

  @override
  String bdRemotesRemoveMessage(String name) {
    return 'Only removes the $name link from this repository. The repository on the server stays.';
  }

  @override
  String get bdRemotesEmptyTitle => 'This repository isn\'t on GitHub yet';

  @override
  String get bdRemotesEmptyMessage =>
      'Creates a new repository on GitHub and pushes your current branch.';

  @override
  String get bdRemotesPublishToGitHub => 'Publish to GitHub';

  @override
  String get bdRemotesPublishAlsoToGitHub =>
      'Also publish to GitHub (adds a remote)';

  @override
  String get bdRemotesPublishConfirm => 'Create and publish';

  @override
  String get bdRemotesNotGitHubNote =>
      'Not a GitHub repository, so pull requests, releases and Actions aren\'t available (gh is GitHub-only).';

  @override
  String get bdRemotesNameLabel => 'Remote name';

  @override
  String get bdRemotesNameTaken => 'A remote with this name already exists';

  @override
  String get bdRemotesNameInvalid => 'No spaces or special characters';

  @override
  String get bdRemotesUrlLabel => 'URL';

  @override
  String get bdRemotesUseHttps => 'Use the HTTPS address';

  @override
  String get bdRemotesUseSsh => 'Use the SSH address';

  @override
  String get bdPublishNameLabel => 'Repository name';

  @override
  String get bdPublishNameHelper =>
      'Use org/name to create it in an organization';

  @override
  String get bdPublishNameInvalid => 'Letters, numbers, - _ . only';

  @override
  String get bdPublishDescriptionLabel => 'Description (optional)';

  @override
  String get bdPublishPrivate => 'Private';

  @override
  String get bdPublishPublic => 'Public';

  @override
  String get bdPublishNoCommitsNote =>
      'There are no commits yet, so this only creates the repository. Push after your first commit.';

  @override
  String get bdEditorTitle => 'Editor for opening files';

  @override
  String get bdEditorMessage =>
      'Enter an editor command to open files with it. Leave it empty to open files with VS Code.';

  @override
  String get bdEditorLabel => 'Editor command';

  @override
  String get bdLogTitle => 'Command log';

  @override
  String get bdLogClear => 'Clear';

  @override
  String get bdLogEmpty => 'No commands run yet';

  @override
  String get bdLogToggleTooltip => 'Show or hide the command log';

  @override
  String get bdDoneFetch => 'Fetched from the remote';

  @override
  String get bdDonePull => 'Pulled';

  @override
  String get bdDonePush => 'Pushed';

  @override
  String bdDonePublish(String branch) {
    return 'Published $branch';
  }

  @override
  String get bdDoneCommit => 'Committed';

  @override
  String bdDoneSwitch(String name) {
    return 'Switched to $name';
  }

  @override
  String bdDoneCreateBranch(String name) {
    return 'Created $name';
  }

  @override
  String bdDoneRenameBranch(String name) {
    return 'Renamed to $name';
  }

  @override
  String bdDoneDeleteBranch(String name) {
    return 'Deleted $name';
  }

  @override
  String bdDoneAddRemote(String name) {
    return 'Added remote $name';
  }

  @override
  String bdDoneRenameRemote(String name) {
    return 'Renamed the remote to $name';
  }

  @override
  String bdDoneSetRemoteUrl(String name) {
    return 'Changed the URL of $name';
  }

  @override
  String bdDoneRemoveRemote(String name) {
    return 'Removed remote $name';
  }

  @override
  String bdDonePublishToGitHub(String name) {
    return 'Created $name on GitHub';
  }

  @override
  String get bdDoneAbort => 'Aborted';

  @override
  String get bdDoneContinue => 'Continued';

  @override
  String get bdErrorGeneric => 'The command failed. See the output below.';

  @override
  String get bdErrorPushRejected =>
      'Push was rejected because the remote has commits you don\'t have. Pull first.';

  @override
  String get bdErrorAuthFailed =>
      'Authentication failed. Check that you\'re logged in with gh auth login, or that your SSH key is registered.';

  @override
  String get bdErrorConflict =>
      'There are conflicts. Open the conflicted files from Changes, fix them, then mark them resolved.';

  @override
  String get bdErrorLocalChanges =>
      'Stopped because uncommitted changes would be overwritten. Commit them first.';

  @override
  String get bdErrorNotFastForward =>
      'History has split, so it can\'t fast-forward. Change the pull method to merge or rebase.';

  @override
  String get bdErrorProtectedBranch =>
      'This branch is protected, so you can\'t push to it directly. Push a new branch and open a pull request.';

  @override
  String get bdErrorBranchNotMerged => 'This branch has unmerged commits.';

  @override
  String get bdErrorNoUpstream => 'No upstream branch. Publish it first.';

  @override
  String get bdErrorAlreadyExists => 'That name already exists.';

  @override
  String get bdErrorRepositoryNotFound =>
      'Remote repository not found. Check the URL and your access.';

  @override
  String get bdErrorNetwork => 'Can\'t reach the server. Check your network.';

  @override
  String get bdErrorNotInstalled =>
      'Program not found. See Check git and gh in the menu.';

  @override
  String bdErrorBranchInOtherWorktree(String path) {
    return 'This branch is checked out in another worktree ($path). Git lets only one worktree check out a branch at a time.';
  }

  @override
  String get bdOpenWorktreeFolder => 'Open that folder';

  @override
  String get bdTimeJustNow => 'just now';

  @override
  String bdTimeMinutesAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n minutes ago',
      one: '1 minute ago',
    );
    return '$_temp0';
  }

  @override
  String bdTimeHoursAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n hours ago',
      one: '1 hour ago',
    );
    return '$_temp0';
  }

  @override
  String bdTimeDaysAgo(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n days ago',
      one: 'yesterday',
    );
    return '$_temp0';
  }

  @override
  String get bdHelpTooltip => 'What\'s this?';

  @override
  String get bdHelpSectionWord => 'The word';

  @override
  String get bdHelpSectionInGit => 'In git';

  @override
  String get bdHelpSectionWhy => 'Why and when';

  @override
  String get bdHelpSectionLinks => 'Learn more';

  @override
  String get bdHelpCaptionBefore => 'Before';

  @override
  String get bdHelpCaptionAfter => 'After';

  @override
  String get bdHelpCaptionAfterFetch => 'After fetch — your main hasn\'t moved';

  @override
  String get bdHelpCaptionAfterPull => 'After pull — your main catches up';

  @override
  String get bdHelpCaptionAheadOne =>
      'feature is one commit ahead of origin/feature (↑1)';

  @override
  String get bdHelpLinkBranchingBasics =>
      'Pro Git — Basic Branching and Merging';

  @override
  String get bdHelpLinkRemoteBranches => 'Pro Git — Remote Branches';

  @override
  String get bdHelpLinkRebasing => 'Pro Git — Rebasing';

  @override
  String get bdHelpFetchVsPullTitle => 'Fetch vs. pull';

  @override
  String get bdHelpFetchVsPullWord =>
      'To fetch is to go and get something; to pull is to draw it toward you.';

  @override
  String get bdHelpFetchVsPullInGit =>
      'Fetch downloads new commits from the remote (GitHub) and only moves the remote labels such as origin/main. Your branch and files stay as they are. Pull does a fetch and then joins those commits into your branch.';

  @override
  String get bdHelpFetchVsPullWhy =>
      'Fetch when you want to see what changed first; it\'s always safe. Pull when you want to catch up right away. Pull can stop if you have uncommitted changes, so commit first.';

  @override
  String get bdHelpUpstreamTitle => 'Upstream and origin';

  @override
  String get bdHelpUpstreamWord =>
      'Upstream is the part of a river the water comes from. Origin is where something comes from.';

  @override
  String get bdHelpUpstreamInGit =>
      'origin is the default name for the remote you cloned from, usually GitHub. The remote branch your branch is paired with (such as origin/feature) is its upstream. The ↑↓ numbers compare your branch with it.';

  @override
  String get bdHelpUpstreamWhy =>
      'With an upstream, plain Push and Pull know where to go. A new branch has none, so the first push is a Publish (git push -u), which sets it.';

  @override
  String get bdHelpFastForwardTitle => 'Fast-forward';

  @override
  String get bdHelpFastForwardWord =>
      'Winding a tape or video quickly forward.';

  @override
  String get bdHelpFastForwardInGit =>
      'When your branch is simply behind and hasn\'t split off, git makes no new commit; it just moves the branch label forward to the latest commit. It only winds forward along commits that already exist.';

  @override
  String get bdHelpFastForwardWhy =>
      'History stays in one clean line and there\'s nothing to conflict. If both sides have different new commits (history has split) it can\'t wind forward, so fast-forward only stops and you need a merge or rebase. A push rejected as non-fast-forward fails for the same reason.';

  @override
  String get bdHelpMergeCommitTitle => 'Merge commit';

  @override
  String get bdHelpMergeCommitWord =>
      'To merge is to join; two roads becoming one.';

  @override
  String get bdHelpMergeCommitInGit =>
      'Keeps both lines of history as they are and adds one new commit whose parents are both of them. The history shows exactly what was joined and when.';

  @override
  String get bdHelpMergeCommitWhy =>
      'It never rewrites commits you\'ve already shared, so it\'s the safest. Good for branches you share with others. The trade-off is extra merge commits in the history.';

  @override
  String get bdHelpRebaseTitle => 'Rebase';

  @override
  String get bdHelpRebaseWord =>
      'Base is what something stands on; to rebase is to set it on a new base.';

  @override
  String get bdHelpRebaseInGit =>
      'Takes your commits off and replays them one by one on top of the commits you just got. The changes are the same, but they become new commits (C\', D\') and the history is a single line.';

  @override
  String get bdHelpRebaseWhy =>
      'Keeps history clean with no merge commits. Use it only on commits you haven\'t pushed yet: rebasing pushed commits makes your history differ from everyone else\'s and needs a force push.';

  @override
  String get bdTabTags => 'Tags';

  @override
  String get bdTabRelease => 'Release';

  @override
  String get bdTabPr => 'PRs';

  @override
  String bdBranchesMergeInto(String head) {
    return 'Merge into $head';
  }

  @override
  String bdMergeTitle(String source, String into) {
    return 'Merge $source into $into';
  }

  @override
  String bdMergeNothing(String source, String into) {
    return '$source has nothing that $into doesn\'t already have';
  }

  @override
  String bdMergeIncoming(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count incoming commits',
      one: '1 incoming commit',
    );
    return '$_temp0';
  }

  @override
  String get bdMergeFastForward => 'Fast-forward';

  @override
  String get bdMergeFastForwardWhen =>
      'Just moves the label forward, no new commit. History stays in one line.';

  @override
  String get bdMergeFastForwardDisabled =>
      'Not possible: the current branch has its own new commits (history has split).';

  @override
  String get bdMergeMergeCommit => 'Merge commit';

  @override
  String get bdMergeMergeCommitWhen =>
      'Keeps both histories and joins them with a merge commit. The safest choice.';

  @override
  String get bdMergeSquash => 'Squash';

  @override
  String get bdMergeSquashWhen =>
      'Squashes the branch\'s commits into one. One feature, one commit.';

  @override
  String bdMergeSquashNote(String source) {
    return 'If you keep using $source after a squash, the same changes can conflict again. Delete the branch after merging.';
  }

  @override
  String get bdMergeMessageLabel => 'Commit message';

  @override
  String get bdMergeConfirm => 'Merge';

  @override
  String bdDoneMerge(String source, String into) {
    return 'Merged $source into $into';
  }

  @override
  String get bdTagsTitle => 'Tags';

  @override
  String get bdTagsNew => 'New tag';

  @override
  String get bdTagsCreate => 'Create';

  @override
  String get bdTagsCreateAndPush => 'Create and push';

  @override
  String bdTagsPushAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return 'Push $_temp0 not on the remote';
  }

  @override
  String get bdTagsPushed => 'On the remote';

  @override
  String get bdTagsLocalOnly => 'Only on this computer';

  @override
  String get bdTagsLightweight => 'Lightweight';

  @override
  String get bdTagsAnnotated => 'Annotated';

  @override
  String get bdTagsPush => 'Push';

  @override
  String get bdTagsDelete => 'Delete';

  @override
  String get bdTagsDeleteRemote => 'Delete from remote';

  @override
  String get bdTagsDeleteRemoteTitle => 'Delete the remote tag?';

  @override
  String bdTagsDeleteRemoteMessage(String tag, String target) {
    return 'Deletes $tag from $target. Others may already have it, so use the next number instead of reusing the name.';
  }

  @override
  String get bdTagsEmptyTitle => 'No tags yet';

  @override
  String get bdTagsEmptyMessage =>
      'A tag is a name for a specific commit, usually a release version like v1.0.0.';

  @override
  String bdTagsPushAfter(String remote) {
    return 'Push to $remote after creating';
  }

  @override
  String get bdTagNameLabel => 'Tag name';

  @override
  String get bdTagNameExists => 'A tag with this name already exists';

  @override
  String get bdTagNameInvalid => 'No spaces, .., or ~ ^ : ? * [ \\';

  @override
  String get bdTagNameNotSemVer =>
      'Not a version (v1.2.3). Allowed, but releases should use versions.';

  @override
  String get bdTagNameMissingV => 'Release tags usually start with v (v1.2.3).';

  @override
  String get bdTagMessageLabel => 'Message';

  @override
  String get bdTagTargetLabel => 'Tag which commit';

  @override
  String bdTagTargetHead(String name) {
    return 'Current position ($name)';
  }

  @override
  String bdDoneCreateTag(String name) {
    return 'Created tag $name';
  }

  @override
  String bdDonePushTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return 'Pushed $_temp0';
  }

  @override
  String bdDoneDeleteTag(String name) {
    return 'Deleted tag $name';
  }

  @override
  String bdDoneDeleteRemoteTag(String name) {
    return 'Deleted tag $name from the remote';
  }

  @override
  String get bdPrTitle => 'Pull request';

  @override
  String get bdPrCreate => 'Create pull request';

  @override
  String get bdPrPublishAndCreate => 'Publish and create';

  @override
  String get bdPrTitleLabel => 'Title';

  @override
  String get bdPrBodyLabel => 'Description';

  @override
  String get bdPrBodyChanges => 'Changes';

  @override
  String get bdPrDraft => 'Create as draft';

  @override
  String get bdPrNotGitHubTitle => 'Not a GitHub repository';

  @override
  String get bdPrNotGitHubMessage =>
      'Pull requests need a GitHub repository — gh only works with GitHub.';

  @override
  String get bdPrGhRequiredTitle => 'Needs gh';

  @override
  String get bdPrDetached => 'Not on a branch';

  @override
  String get bdPrOnDefaultTitle => 'You\'re on the default branch';

  @override
  String get bdPrOnDefaultMessage =>
      'Pull requests come from a work branch. Create one in Branches.';

  @override
  String bdPrNoneTitle(String head) {
    return '$head has no pull request yet';
  }

  @override
  String bdPrNoneMessage(String base) {
    return 'Open a pull request into $base to review, check and merge it on GitHub.';
  }

  @override
  String get bdPrOpenOnGitHub => 'Open on GitHub';

  @override
  String get bdPrStateOpen => 'Open';

  @override
  String get bdPrStateDraft => 'Draft';

  @override
  String get bdPrStateMerged => 'Merged';

  @override
  String get bdPrStateClosed => 'Closed';

  @override
  String get bdPrNoChecks => 'No checks';

  @override
  String bdPrChecksPassed(int n) {
    return '$n passed';
  }

  @override
  String bdPrChecksFailed(int n) {
    return '$n failed';
  }

  @override
  String bdPrChecksPending(int n) {
    return '$n running';
  }

  @override
  String get bdPrApproved => 'Approved';

  @override
  String get bdPrReviewRequired => 'Review required';

  @override
  String get bdPrBlockedDraft =>
      'Draft pull requests can\'t be merged. Mark it ready for review on GitHub.';

  @override
  String get bdPrBlockedConflict =>
      'It conflicts with the base branch. Merge the base branch in and resolve the conflicts.';

  @override
  String bdPrBlockedChecks(String names) {
    return 'Some checks failed: $names';
  }

  @override
  String bdPrBlockedPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count checks are',
      one: '1 check is',
    );
    return '$_temp0 still running.';
  }

  @override
  String get bdPrBlockedReview =>
      'A review may be required. If merging is refused, check on GitHub.';

  @override
  String get bdPrMethodMerge => 'Merge commit';

  @override
  String get bdPrMethodSquash => 'Squash and merge';

  @override
  String get bdPrMethodRebase => 'Rebase and merge';

  @override
  String get bdPrDeleteBranch => 'Delete the branch after merging';

  @override
  String get bdPrMerge => 'Merge';

  @override
  String get bdPrMerging => 'Merging…';

  @override
  String get bdDonePrCreated => 'Pull request created';

  @override
  String bdDonePrMerged(int number) {
    return 'Merged pull request #$number';
  }

  @override
  String get bdReleaseTitle => 'Release';

  @override
  String bdReleaseLatest(String tag) {
    return 'Latest release $tag';
  }

  @override
  String get bdReleaseNoTags => 'No releases yet';

  @override
  String get bdReleaseIntro =>
      'Walks you through version bump → PR → merge → tag → CI.';

  @override
  String get bdReleaseNeedsGitHub =>
      'The release wizard needs a GitHub repository. You can still create tags in Tags.';

  @override
  String get bdReleaseStart => 'New release';

  @override
  String get bdReleaseNew => 'New release';

  @override
  String bdReleaseNewVersion(String tag) {
    return 'New release $tag';
  }

  @override
  String get bdReleaseCancel => 'Stop';

  @override
  String get bdReleaseCancelTitle => 'Stop this release?';

  @override
  String bdReleaseCancelMessage(String branch) {
    return 'The $branch branch and pull request made so far stay. Delete them yourself if you don\'t need them.';
  }

  @override
  String get bdReleaseCancelAfterTag =>
      'The tag is already pushed. This only closes the wizard; check CI and the release on GitHub.';

  @override
  String bdReleaseDone(String tag) {
    return '$tag is released';
  }

  @override
  String get bdReleasePrerelease => 'Pre-release';

  @override
  String get bdReleasePushAndPr => 'Push and create PR';

  @override
  String get bdStepCheck => 'Check';

  @override
  String get bdStepVersion => 'Version';

  @override
  String get bdStepPr => 'Pull request';

  @override
  String get bdStepMerge => 'Merge';

  @override
  String get bdStepTag => 'Tag';

  @override
  String get bdStepNotes => 'Release notes';

  @override
  String get bdStepNotesCi => 'Notes (after CI release)';

  @override
  String get bdStepNotesCiSummary => 'CI creates the release';

  @override
  String get bdStepCi => 'CI';

  @override
  String get bdStepNext => 'Next';

  @override
  String get bdStepCheckDone => 'All passed';

  @override
  String bdStepMergeDone(int number) {
    return 'PR #$number merged';
  }

  @override
  String get bdCheckCleanTree => 'No uncommitted changes';

  @override
  String get bdCheckShowChanges => 'Show changes';

  @override
  String bdCheckOnDefault(String branch) {
    return 'On the default branch ($branch)';
  }

  @override
  String get bdCheckSynced => 'Nothing to pull or push';

  @override
  String get bdCheckGitHub => 'GitHub remote and gh login';

  @override
  String get bdCheckGitBash =>
      'Git for Windows bash (for the version bump script)';

  @override
  String bdCheckChangesSince(int count, String tag) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits',
      one: '1 commit',
    );
    return '$_temp0 since $tag';
  }

  @override
  String get bdCheckFirstRelease => 'This is the first release';

  @override
  String bdCheckWorkflowCi(String file) {
    return '$file creates the release when a tag is pushed. The app tags and then watches CI.';
  }

  @override
  String get bdManualBuildTitle => 'Build check before tagging (recommended)';

  @override
  String get bdManualBuildWhy =>
      'Files that affect the build changed since the last release. Check that every platform builds before tagging. A manual run never publishes.';

  @override
  String get bdManualBuildStart => 'Run build check';

  @override
  String bdManualBuildShort(String state) {
    return 'build check $state';
  }

  @override
  String get bdDoneManualBuildStarted => 'Build check started';

  @override
  String bdVersionCurrent(String version, String source) {
    return 'Current $version ($source)';
  }

  @override
  String get bdVersionFromTag => 'last tag';

  @override
  String get bdVersionRecommended => 'Suggested';

  @override
  String bdVersionReason(int feats, int fixes, int breaking) {
    return '$feats features · $fixes fixes · $breaking breaking';
  }

  @override
  String get bdVersionCustom => 'Custom version';

  @override
  String get bdVersionFiles => 'Files to change';

  @override
  String get bdVersionNoFiles => 'No version file, so only the tag is created.';

  @override
  String get bdVersionCommit => 'Create release branch and commit';

  @override
  String get bdBumpFinal => 'Final';

  @override
  String bdDoneReleaseCommit(String tag) {
    return 'Committed the $tag version bump';
  }

  @override
  String bdMergeWaiting(int number) {
    return 'Waiting for PR #$number to merge — merging on GitHub works too';
  }

  @override
  String bdTagCheckPrMerged(int number) {
    return 'PR #$number is merged';
  }

  @override
  String bdTagCheckSynced(String branch) {
    return 'On $branch with nothing to pull or push';
  }

  @override
  String bdTagCheckVersion(String tag) {
    return 'Version files match $tag';
  }

  @override
  String bdTagCheckVersionWrong(String version) {
    return 'The version is $version. The version bump PR may not be merged yet.';
  }

  @override
  String bdTagCheckFree(String tag) {
    return '$tag doesn\'t exist yet';
  }

  @override
  String bdTagConfirmTitle(String tag) {
    return 'Push tag $tag?';
  }

  @override
  String bdTagConfirmMessage(String tag, String branch) {
    return 'Tags the merge commit on $branch as $tag. Pushing publishes the release, and tags aren\'t moved or deleted afterwards.';
  }

  @override
  String get bdTagConfirmPush => 'Tag and push';

  @override
  String bdDoneTagPushed(String tag) {
    return 'Pushed $tag';
  }

  @override
  String get bdNotesLabel => 'Release notes (Markdown)';

  @override
  String get bdNotesFeatures => 'New features';

  @override
  String get bdNotesFixes => 'Bug fixes';

  @override
  String get bdNotesOther => 'Other changes';

  @override
  String get bdNotesCreateRelease => 'Create GitHub release';

  @override
  String get bdNotesEdit => 'Edit notes';

  @override
  String get bdDoneReleaseCreated => 'GitHub release created';

  @override
  String get bdDoneNotesSaved => 'Release notes saved';

  @override
  String bdCiWaitingForRun(String tag) {
    return 'Looking for the workflow run for $tag';
  }

  @override
  String get bdCiOpenInBrowser => 'Open in browser';

  @override
  String get bdCiRerunFailed => 'Re-run failed jobs';

  @override
  String get bdDoneRerun => 'Re-running failed jobs';

  @override
  String get bdRunQueued => 'queued';

  @override
  String get bdRunRunning => 'running';

  @override
  String get bdRunSuccess => 'succeeded';

  @override
  String get bdRunFailure => 'failed';

  @override
  String get bdRunCancelled => 'cancelled';

  @override
  String get bdRunSkipped => 'skipped';

  @override
  String get bdHelpCaptionAfterSquash =>
      'After a squash merge — one new commit S on main';

  @override
  String get bdHelpCaptionTag =>
      'v1.0.0 and v1.1.0 stay put; main keeps moving forward';

  @override
  String get bdHelpLinkGitHubMergeMethods => 'GitHub — About merge methods';

  @override
  String get bdHelpLinkTagging => 'Pro Git — Tagging';

  @override
  String get bdHelpSquashTitle => 'Squash';

  @override
  String get bdHelpSquashWord => 'To press something flat.';

  @override
  String get bdHelpSquashInGit =>
      'Presses the branch\'s commits into a single commit on the target branch. The changes are the same; only the number of commits becomes one.';

  @override
  String get bdHelpSquashWhy =>
      'Keeps work-in-progress commits like \'fix typo\' out of the main history: one feature, one commit. Common when merging pull requests. The original commits don\'t reach the default branch, so delete the merged branch instead of reusing it.';

  @override
  String get bdHelpTagTitle => 'Tags (annotated and lightweight)';

  @override
  String get bdHelpTagWord => 'A tag is a label you attach to something.';

  @override
  String get bdHelpTagInGit =>
      'A name attached to one commit. A branch label moves forward with new commits; a tag stays on its commit. An annotated tag also stores who made it, when, and a message; a lightweight tag stores only the name.';

  @override
  String get bdHelpTagWhy =>
      'Use annotated tags for release versions (v1.2.0): the release is recorded, and GitHub releases and CI run from the tag. Don\'t move or delete a pushed tag; if it\'s wrong, tag the next number.';

  @override
  String get bdHeaderMergedAndGone => 'Merged · deleted on remote';

  @override
  String get bdHeaderMergedAndGoneTooltip =>
      'This branch is already merged into the default branch and was deleted on the remote. Publishing it again would bring the deleted branch back.';

  @override
  String bdBannerMergedAndGone(String branch) {
    return 'This branch was merged and deleted on the remote. Go back to $branch';
  }

  @override
  String bdBannerSwitchTo(String branch) {
    return 'Switch to $branch';
  }

  @override
  String bdBannerCreatePr(String branch) {
    return '$branch is pushed but has no pull request yet';
  }

  @override
  String get bdPrBaseLabel => 'Base branch';

  @override
  String bdPrBaseNotDefault(String base) {
    return 'Merges into a branch other than the default ($base) — for a PR stacked on another feature branch.';
  }

  @override
  String get bdTabCi => 'CI';

  @override
  String get bdCiTitle => 'Workflow runs';

  @override
  String get bdCiNotGitHubMessage =>
      'Actions need a GitHub repository — gh only works with GitHub.';

  @override
  String bdCiEmptyTitle(String branch) {
    return 'No runs on $branch yet';
  }

  @override
  String get bdCiEmptyMessage =>
      'Runs triggered by pushes, pull requests or tags show up here.';

  @override
  String get bdCiRerun => 'Re-run';

  @override
  String get bdCiCancel => 'Cancel run';

  @override
  String get bdCiDispatch => 'Run workflow';

  @override
  String get bdCiDispatchNeedsPush =>
      'Manual runs need a branch that\'s on the remote. Publish it first.';

  @override
  String bdCiDispatchTitle(String file) {
    return 'Run $file';
  }

  @override
  String bdCiDispatchMessage(String branch) {
    return 'Runs the workflow on $branch. For workflows that need inputs, run them in the browser.';
  }

  @override
  String get bdCiDispatchConfirm => 'Run';

  @override
  String bdDoneDispatched(String file) {
    return 'Started $file';
  }

  @override
  String get bdDoneRunCancelled => 'Run cancelled';

  @override
  String bdNotifyRunTitle(String name, String state) {
    return '$name $state';
  }

  @override
  String bdNotifyReleaseRun(String tag, String state) {
    return '$tag release CI $state';
  }

  @override
  String bdNotifyManualBuild(String state) {
    return 'Build check $state';
  }

  @override
  String get bdPrFilterMine => 'Mine';

  @override
  String get bdPrFilterReview => 'To review';

  @override
  String get bdPrFilterOpen => 'All open';

  @override
  String get bdPrListEmpty => 'No open pull requests';

  @override
  String get bdPrCurrentBranch => 'Current branch';

  @override
  String get bdPrCheckout => 'Check out this PR';

  @override
  String get bdPrCheckoutWhy =>
      'Fetches the PR\'s branch and switches to it — to try it out or fix something.';

  @override
  String bdDonePrCheckout(int number, String branch) {
    return 'Switched to $branch from PR #$number';
  }

  @override
  String get bdReleasesTitle => 'Releases';

  @override
  String get bdReleasesEmpty => 'No GitHub releases';

  @override
  String get bdReleasesLoadFailed => 'Couldn\'t load releases';

  @override
  String get bdReleaseLatestPill => 'Latest';

  @override
  String get bdReleaseDraft => 'Draft';

  @override
  String get bdReleaseMakeFinal => 'Mark as full release';

  @override
  String get bdReleaseMakePrerelease => 'Mark as pre-release';

  @override
  String get bdReleasePublishDraft => 'Publish draft';

  @override
  String get bdReleaseDelete => 'Delete release';

  @override
  String bdReleaseDeleteTitle(String tag) {
    return 'Delete the $tag release?';
  }

  @override
  String get bdReleaseDeleteMessage =>
      'The GitHub release and its files are removed. People may have downloaded them already.';

  @override
  String bdReleaseDeleteTagToo(String tag) {
    return 'Also delete the $tag tag on GitHub (the local tag stays)';
  }

  @override
  String bdDoneReleaseDeleted(String tag) {
    return 'Deleted the $tag release';
  }

  @override
  String bdDoneReleaseMadeFinal(String tag) {
    return '$tag is now a full release';
  }

  @override
  String bdDoneReleaseMadePrerelease(String tag) {
    return '$tag is now a pre-release';
  }

  @override
  String bdDoneReleasePublished(String tag) {
    return 'Published the $tag draft';
  }

  @override
  String get bdNotesEditTab => 'Edit';

  @override
  String get bdNotesPreviewTab => 'Preview';

  @override
  String get bdNotesEmpty => 'Nothing to preview';

  @override
  String bdTagVersionMismatch(String file, String version, String tag) {
    return '$file says $version, but the tag is $tag.';
  }

  @override
  String get bdTagVersionMismatchWhy =>
      'A release tag goes on the commit that bumps the version — the release wizard does the bump PR through the tag in order.';

  @override
  String get bdTagVersionMismatchCi =>
      'In this repository pushing a tag makes CI build the release, and CI stops when the versions differ.';

  @override
  String get bdTagVersionMismatchBlocked =>
      'So pushing is blocked. Turn off push to create it only locally.';

  @override
  String get bdTagOpenReleaseWizard => 'Open the release wizard';

  @override
  String get bdTabHistory => 'History';

  @override
  String get bdMenuAutoFetch => 'Auto fetch (every 5 min and on return)';

  @override
  String get bdChangesAmendToggle => 'Amend the last commit';

  @override
  String get bdChangesAmend => 'Amend';

  @override
  String get bdChangesAmendPushedWarning =>
      'This commit is already on the remote. Amending splits the history and needs a force push (force-with-lease).';

  @override
  String get bdDoneAmend => 'Amended the last commit';

  @override
  String get bdChangesDiscard => 'Discard changes';

  @override
  String bdChangesDiscardMessage(String path) {
    return 'Throws away the uncommitted changes in $path and goes back to the last staged (or committed) version. This can\'t be undone.';
  }

  @override
  String get bdChangesDeleteUntracked => 'Delete file';

  @override
  String bdChangesDeleteUntrackedMessage(String path) {
    return 'Deletes $path, which git doesn\'t track. It doesn\'t go to the trash.';
  }

  @override
  String get bdConflictUseMine => 'Use mine';

  @override
  String get bdConflictUseIncoming => 'Use incoming';

  @override
  String get bdConflictByBlock => 'Resolve block by block';

  @override
  String bdConflictSheetTitle(String name) {
    return 'Resolve conflicts in $name';
  }

  @override
  String bdConflictBlockTitle(int index, int total) {
    return 'Conflict $index of $total';
  }

  @override
  String get bdConflictSideMine => 'Mine';

  @override
  String get bdConflictSideIncoming => 'Incoming';

  @override
  String get bdConflictKeepBoth => 'Keep both (top, then bottom)';

  @override
  String get bdConflictEmptySide => '(empty)';

  @override
  String bdConflictPickHint(int left) {
    return 'Pick a side for each block. $left left.';
  }

  @override
  String get bdConflictApply => 'Apply and mark resolved';

  @override
  String get bdConflictApplyNote =>
      'Rewrites the file as you chose and runs git add. To edit by hand, open it in your editor.';

  @override
  String get bdConflictBroken =>
      'The conflict markers are damaged, so the app can\'t read them. Fix the file in your editor.';

  @override
  String get bdConflictNone =>
      'This file has no conflict markers. If you already fixed it, just press Mark resolved.';

  @override
  String get bdConflictUnreadable =>
      'Can\'t read the file (it may be binary or deleted). Use \"Use mine\" or \"Use incoming\" instead.';

  @override
  String bdDoneConflictResolved(String name) {
    return '$name: conflict resolved';
  }

  @override
  String get bdChangesOperationTitle => 'The operation isn\'t finished yet';

  @override
  String get bdChangesOperationMessage =>
      'All conflicts are resolved. Press Continue above to finish, or Abort to go back to before it started.';

  @override
  String get bdConflictReopen => 'Back to conflicted';

  @override
  String bdConflictReopenMessage(String path) {
    return 'Puts $path back the way it was right after the conflict. What you resolved so far is lost and the conflict markers come back.';
  }

  @override
  String get bdConflictReopenConfirm => 'Reopen conflict';

  @override
  String get bdConflictMarkersLeftTitle =>
      'Conflict markers are still in the file';

  @override
  String bdConflictMarkersLeftMessage(String path, int count) {
    return '$path still has $count `<<<<<<<` marker(s). If you mark it resolved now, the markers get committed as they are. Clean it up first with \"Resolve block by block\" or in your editor.';
  }

  @override
  String get bdConflictMarkersLeftConfirm => 'Mark resolved anyway';

  @override
  String bdDoneFileAction(String name) {
    return '$name: done';
  }

  @override
  String get bdStashTitle => 'Stashes';

  @override
  String get bdStashSave => 'Stash changes';

  @override
  String get bdStashSaveFile => 'Stash this file only';

  @override
  String get bdStashFileToStage => 'Move to staged';

  @override
  String bdStashFileOverwriteMessage(String path) {
    return '$path already has changes. They will be overwritten with the stashed version.';
  }

  @override
  String get bdStashEmpty => 'Couldn\'t load the file list.';

  @override
  String bdStashWhy(int count) {
    return 'Puts your $count changes aside without committing, including untracked files. Bring them back later with Apply.';
  }

  @override
  String get bdStashMessageLabel => 'Note (optional)';

  @override
  String get bdStashPop => 'Apply and remove (pop)';

  @override
  String get bdStashApply => 'Apply and keep (apply)';

  @override
  String get bdStashDrop => 'Delete';

  @override
  String get bdStashDropTitle => 'Delete this stash?';

  @override
  String bdStashDropMessage(String text) {
    return 'The changes saved in \'$text\' will be lost.';
  }

  @override
  String get bdStashAndRetry => 'Stash and retry';

  @override
  String get bdStashAutoMessage => 'Branch Dock: auto stash';

  @override
  String get bdDoneStashSaved => 'Stashed';

  @override
  String get bdDoneStashApplied => 'Stash applied';

  @override
  String get bdDoneStashDropped => 'Stash deleted';

  @override
  String get bdDoneStashAndRetry =>
      'Stashed your changes and ran it again. Restore them from Stashes in Changes.';

  @override
  String get bdPushOptionsTooltip => 'Push options';

  @override
  String get bdPushOptionsTitle => 'Push options';

  @override
  String get bdPushFollowTags => 'Push tags too (--follow-tags)';

  @override
  String get bdPushFollowTagsWhy =>
      'Also pushes annotated tags on the commits you push. Applies to this repository only.';

  @override
  String get bdPushForceTitle => 'Force push (force-with-lease)';

  @override
  String get bdPushForceWhy =>
      'Only after amending or rebasing commits you already pushed. git refuses if the remote has commits you haven\'t seen, so nobody else\'s work is overwritten.';

  @override
  String bdPushForceBlockedDefault(String branch) {
    return 'Force push is blocked on the default branch ($branch) — it could overwrite other people\'s history.';
  }

  @override
  String get bdPushForce => 'Force push';

  @override
  String bdPushForceConfirmTitle(String branch) {
    return 'Force push $branch?';
  }

  @override
  String bdPushForceConfirmMessage(String branch, String upstream) {
    return 'Replaces $upstream with your $branch. If someone pushed since your last fetch, git refuses.';
  }

  @override
  String get bdOperationSkip => 'Skip';

  @override
  String get bdOperationSkipTooltip =>
      'Drops the conflicting commit and continues the rebase';

  @override
  String get bdDoneSkip => 'Skipped the commit';

  @override
  String get bdBranchesSetUpstream => 'Set upstream';

  @override
  String bdBranchesSetUpstreamWhy(String branch) {
    return 'Chooses the remote branch $branch pushes to and pulls from.';
  }

  @override
  String get bdBranchesUpstreamLabel => 'Remote branch';

  @override
  String bdDoneSetUpstream(String branch, String upstream) {
    return '$branch now tracks $upstream';
  }

  @override
  String get bdBranchesCleanup => 'Clean up merged branches';

  @override
  String bdCleanupWhy(String base) {
    return 'Local branches already merged into $base, or deleted on the remote. Remote branches aren\'t touched.';
  }

  @override
  String get bdCleanupMerged => 'Merged';

  @override
  String get bdCleanupGoneNotMerged =>
      'Gone on remote · not merged — its commits get hard to find';

  @override
  String bdCleanupConfirm(int count) {
    return 'Delete $count';
  }

  @override
  String bdCleanupNothing(String base) {
    return 'Nothing to clean up (no branches merged into $base)';
  }

  @override
  String bdDoneCleanup(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count branches',
      one: '1 branch',
    );
    return 'Cleaned up $_temp0';
  }

  @override
  String get bdTagsCommitsSince => 'Commits since previous tag';

  @override
  String bdTagsCommitsBetween(String from, String to) {
    return '$from → $to';
  }

  @override
  String bdTagsCommitsUpTo(String tag) {
    return 'Up to $tag';
  }

  @override
  String bdTagsCommitsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits',
      one: '1 commit',
    );
    return '$_temp0';
  }

  @override
  String get bdTagsCheckout => 'Check out this tag';

  @override
  String bdTagsCheckoutTitle(String tag) {
    return 'Check out $tag?';
  }

  @override
  String get bdTagsCheckoutMessage =>
      'You\'ll see the files exactly as they were at the tag. You won\'t be on any branch (\'detached HEAD\'), so create a branch before committing here.';

  @override
  String bdDoneCheckoutTag(String tag) {
    return 'Checked out $tag';
  }

  @override
  String get bdBannerDetached =>
      'You\'re not on a branch. Create one before committing here';

  @override
  String get bdHistoryTitle => 'History';

  @override
  String bdHistoryUnpushed(int count) {
    return '↑ $count not pushed';
  }

  @override
  String get bdHistoryNotPushed => 'not pushed';

  @override
  String get bdHistoryCopyHash => 'Copy hash';

  @override
  String get bdHistoryBranchHere => 'Create branch here';

  @override
  String get bdHistoryTagHere => 'Tag this commit';

  @override
  String get bdHelpLinkStashing => 'Pro Git — Stashing and Cleaning';

  @override
  String get bdHelpCaptionStash =>
      'Uncommitted changes W put aside at the top of the stash list — main is unchanged';

  @override
  String get bdHelpStashTitle => 'Stash';

  @override
  String get bdHelpStashWord =>
      'To stash is to put something away for later, like into a drawer.';

  @override
  String get bdHelpStashInGit =>
      'Saves your uncommitted changes outside the branch history and resets the working tree to clean. Stashes pile up in a list (newest on top) and can be applied later on any branch.';

  @override
  String get bdHelpStashWhy =>
      'Use it when it\'s too early to commit but you need to switch branches or pull. \'pop\' applies and removes it; \'apply\' keeps it in the list. Add a note — old stashes are easy to forget.';

  @override
  String get bdHelpCaptionDetached =>
      'HEAD points straight at the v1.0.0 commit, not at a branch';

  @override
  String get bdHelpDetachedTitle => 'Detached HEAD';

  @override
  String get bdHelpDetachedWord =>
      'Detached means separated. HEAD means \'where you are now\'.';

  @override
  String get bdHelpDetachedInGit =>
      'Normally HEAD points at a branch label, and committing moves that label forward. Checking out a tag or commit makes HEAD point straight at the commit, detached from any branch.';

  @override
  String get bdHelpDetachedWhy =>
      'Safe for trying out or comparing an old version. Commits made here belong to no branch and are hard to find once you move away — create a branch first if you want to commit.';

  @override
  String get bdHelpForceTitle => 'Force push (force-with-lease)';

  @override
  String get bdHelpForceWord =>
      'Force means by force; a lease is an agreement — here, \'only if it\'s still how I last saw it\'.';

  @override
  String get bdHelpForceInGit =>
      'After amending or rebasing commits you already pushed, your history has split from the remote and a normal push is rejected. A force push replaces the remote branch with yours. --force-with-lease only does so if the remote is exactly as you last fetched it, and refuses if someone pushed in between.';

  @override
  String get bdHelpForceWhy =>
      'Only on a work branch you use alone, after tidying its history. Never on shared branches, especially main. This app doesn\'t offer plain --force, and blocks force push on the default branch.';

  @override
  String get bdMenuBrowse => 'Open repository in browser';

  @override
  String get bdMenuSnapRight => 'Snap to right edge';

  @override
  String get bdMenuSnapLeft => 'Snap to left edge';

  @override
  String get bdStartInitRepository => 'Make this folder a git repository';

  @override
  String get bdCloneTitle => 'Clone from GitHub';

  @override
  String get bdCloneSearch => 'Find one of your repositories';

  @override
  String get bdCloneEmpty => 'No repositories';

  @override
  String get bdCloneNoFolder => 'Not chosen yet';

  @override
  String get bdCloneChooseFolder => 'Choose folder';

  @override
  String bdCloneExists(String path) {
    return 'A folder with that name already exists. Choose another parent folder: $path';
  }

  @override
  String get bdCloneParentLabel =>
      'Parent folder (a new folder is created inside)';

  @override
  String get bdCloneParentHint =>
      'Cloning creates a new folder named after the repository. You do not need to create it first.';

  @override
  String bdCloneTarget(String path) {
    return 'New folder: $path';
  }

  @override
  String get bdClonePickConfirm => 'Clone inside this folder';

  @override
  String get bdCloneListFailed => 'Could not load your repositories';

  @override
  String get bdCloneReload => 'Reload';

  @override
  String get bdCloneFailed => 'Could not clone';

  @override
  String get bdCloneConfirm => 'Clone and open';

  @override
  String get bdCloneRunning => 'Cloning…';

  @override
  String get bdLoginTitle => 'Log in to GitHub';

  @override
  String get bdLoginSsh => 'SSH';

  @override
  String get bdLoginHttps => 'HTTPS';

  @override
  String get bdLoginSshRecommended => 'SSH recommended';

  @override
  String get bdLoginSshWhy =>
      'With an SSH remote or an SSH session, logging in over HTTPS can leave git push authenticating separately.';

  @override
  String get bdLoginStepKey => 'Check for an SSH key';

  @override
  String get bdLoginStepKeyFound => 'This key will be added to GitHub';

  @override
  String get bdLoginStepKeyMissing =>
      'No key found. Create one in a terminal with the command below (a passphrase is recommended). The app never handles keys or passphrases.';

  @override
  String get bdLoginStepLogin => 'Log in';

  @override
  String get bdLoginStepLoginWhy =>
      'Log in to GitHub in the browser and enter a one-time code.';

  @override
  String get bdLoginLoggedIn => 'You\'re logged in';

  @override
  String get bdLoginStart => 'Log in with browser';

  @override
  String get bdLoginDeviceHowTo =>
      'If no browser opens, or you\'re on a remote server, open this address on any device and enter the code.';

  @override
  String get bdLoginStepUpload => 'Add the public key';

  @override
  String get bdLoginStepUploadWhy =>
      'Registers the chosen public key with your GitHub account. Skipped if it\'s already there.';

  @override
  String get bdLoginUploadKey => 'Add key';

  @override
  String get bdLoginNeedsKeyScope =>
      'Missing permission to add keys. Add it with the command below in a terminal, then try again.';

  @override
  String get bdLoginStepTest => 'Test the connection';

  @override
  String get bdLoginStepTestWhy =>
      'Connects to GitHub over SSH. The first time, github.com\'s host key is added to known_hosts.';

  @override
  String get bdLoginSshFailed =>
      'Couldn\'t connect. Check that the key is added to GitHub and loaded in ssh-agent.';

  @override
  String get bdLoginTest => 'Test';

  @override
  String get bdLoginChecking => 'Checking…';

  @override
  String get bdLoginStepProtocol => 'Use SSH for git';

  @override
  String get bdLoginStepProtocolWhy =>
      'gh will use SSH addresses from now on. Switch existing HTTPS remotes in Remotes → Change URL.';

  @override
  String get bdLoginUseSshProtocol => 'Use SSH';

  @override
  String get bdLoginAgentTip =>
      'To avoid typing the passphrase every time, use ssh-add --apple-use-keychain on macOS, or ssh-agent elsewhere.';

  @override
  String get bdDoneProtocolSsh => 'gh now uses SSH for git';

  @override
  String bdForkTitle(String parent) {
    return 'Fork of $parent';
  }

  @override
  String get bdForkAddWhy =>
      'Add the original repository as the upstream remote to bring in its new commits.';

  @override
  String get bdForkSyncWhy =>
      'Fetches new commits from the original (upstream) and merges them into your current branch.';

  @override
  String get bdForkAddUpstream => 'Add upstream';

  @override
  String get bdForkSync => 'Sync from upstream';

  @override
  String get bdRemotesGhDefault => 'Repository gh uses (PRs, releases, CI)';

  @override
  String get bdRemotesGhDefaultNone => 'Not set';

  @override
  String bdDoneGhDefault(String repo) {
    return 'gh now uses $repo';
  }

  @override
  String get bdReleaseNeedsRemote =>
      'No remote to release to. Publish it from Remotes first.';

  @override
  String bdReleaseNeedsFiles(String files) {
    return 'Can\'t release: files the release workflow uses are missing: $files. CI could not build the packages after tagging.';
  }

  @override
  String get bdReleaseDirectOnlyNotGitHub =>
      'Not a GitHub repository, so this uses direct commit (check → version → tag). Do PRs, release notes and CI on your host\'s website.';

  @override
  String get bdReleaseDirectOnly =>
      'Without gh, only direct commit is available.';

  @override
  String get bdReleaseDirectMode => 'Direct commit';

  @override
  String bdReleaseDirectModeWhy(String branch) {
    return 'Commits the version bump straight to $branch and pushes it with the tag, no PR. Only for repositories you work on alone — protected branches reject the push.';
  }

  @override
  String bdTagCheckSyncedDirect(String branch) {
    return 'On $branch with no remote commits you\'re missing';
  }

  @override
  String get bdVersionUsesScript =>
      'Uses the repository\'s scripts/bump-version.sh (lock files included, same result as the conventions).';

  @override
  String bdVersionLockFiles(String files) {
    return 'Lock files updated too: $files';
  }

  @override
  String get bdVersionFileChoose => 'Change version file';

  @override
  String bdVersionFileCustom(String path) {
    return 'Version file: $path (custom)';
  }

  @override
  String get bdVersionFileTitle => 'Version file';

  @override
  String get bdVersionFileWhy =>
      'For when the version file isn\'t found or is the wrong one. The first group in the pattern is the version. Applies to this repository only.';

  @override
  String get bdVersionFilePath => 'File (path in the repository)';

  @override
  String get bdVersionFilePattern => 'Version line pattern';

  @override
  String bdVersionFileFound(String version) {
    return 'Found: $version';
  }

  @override
  String get bdVersionFileNotFound =>
      'File missing, or no version matches the pattern';

  @override
  String get bdVersionFileAuto => 'Back to auto-detect';

  @override
  String get bdRollbackTitle => 'Roll back release';

  @override
  String bdRollbackConfirmTitle(String tag) {
    return 'Roll back $tag?';
  }

  @override
  String bdRollbackMessage(String next) {
    return 'Deletes the GitHub release, the remote tag and the local tag. People may already have it, so don\'t reuse the number — release the next one ($next) instead.';
  }

  @override
  String bdDoneRollback(String tag) {
    return 'Rolled back $tag';
  }

  @override
  String get bdDiffBinary => 'Binary file — no text diff';

  @override
  String get bdDiffEmpty => 'No differences';

  @override
  String bdDiffTruncated(int count) {
    return 'Showing the first $count lines only. Open it in your editor for the rest.';
  }

  @override
  String bdHeaderCherryPicking(int count) {
    return 'Cherry-picking · $count conflicts';
  }

  @override
  String bdHeaderReverting(int count) {
    return 'Reverting · $count conflicts';
  }

  @override
  String get bdOperationAbortPickMessage =>
      'Goes back to before it started. Any conflict resolutions you\'ve made are lost.';

  @override
  String get bdHistoryBranchLabel => 'Branch';

  @override
  String bdHistoryOtherBranchHint(String head) {
    return 'Another branch\'s history. Use \'Bring into\' in a commit\'s menu to copy it onto $head.';
  }

  @override
  String get bdHistoryViewChanges => 'View changes';

  @override
  String bdHistoryFilesChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files changed',
      one: '1 file changed',
    );
    return '$_temp0';
  }

  @override
  String get bdHistoryMergeNote => 'merge commit — changes it brought in';

  @override
  String get bdHistoryRevert => 'Revert this commit';

  @override
  String bdHistoryRevertTitle(String hash) {
    return 'Revert $hash?';
  }

  @override
  String get bdHistoryRevertMessage =>
      'Makes a new commit that undoes this one. History isn\'t rewritten, so it\'s safe even for commits you\'ve pushed.';

  @override
  String get bdHistoryRevertUnpushed =>
      'Makes a new commit that undoes this one. Since it isn\'t pushed yet, you could also amend or fix it in a new commit.';

  @override
  String get bdHistoryCherryPick => 'Bring in';

  @override
  String bdHistoryCherryPickMenu(String head) {
    return 'Bring into $head (cherry-pick)';
  }

  @override
  String bdHistoryCherryPickTitle(String hash, String head) {
    return 'Bring $hash into $head?';
  }

  @override
  String get bdHistoryCherryPickMessage =>
      'Copies the same change onto your current branch as a new commit — for taking just one commit without merging the whole branch.';

  @override
  String bdDoneRevert(String hash) {
    return 'Reverted $hash';
  }

  @override
  String bdDoneCherryPick(String hash) {
    return 'Brought in $hash';
  }

  @override
  String get bdMenuPalette => 'Command palette';

  @override
  String get bdPaletteHint =>
      'What do you want to do? (e.g. push, branch, tag)';

  @override
  String get bdPaletteEmpty => 'No matching commands';

  @override
  String get bdPaletteGroupActions => 'Action';

  @override
  String get bdPaletteGroupTabs => 'Tab';

  @override
  String get bdPaletteGroupBranches => 'Branch';

  @override
  String get bdPaletteGroupRepos => 'Repository';

  @override
  String bdPaletteGoToTab(String name) {
    return 'Go to $name';
  }

  @override
  String bdPaletteSwitchTo(String branch) {
    return 'Switch to $branch';
  }

  @override
  String get bdHelpCaptionAfterRevert => 'C stays; a new commit C⁻ undoes it';

  @override
  String get bdHelpCaptionAfterCherryPick =>
      'The change from feature\'s D is copied onto main as a new commit D\'';

  @override
  String get bdHelpRevertTitle => 'Revert';

  @override
  String get bdHelpRevertWord =>
      'To revert is to go back to how something was.';

  @override
  String get bdHelpRevertInGit =>
      'Doesn\'t delete the commit — it adds a new commit that applies the opposite change. Both the original and the revert stay in history.';

  @override
  String get bdHelpRevertWhy =>
      'Use it when a commit you\'ve already pushed causes trouble. History isn\'t rewritten, so nobody else is affected and no force push is needed. For commits not yet pushed, amending is cleaner.';

  @override
  String get bdHelpCaptionBeforeReset => 'Before: main points at D';

  @override
  String get bdHelpCaptionAfterReset =>
      'After: main moved to B. C and D look gone but are still in the reflog';

  @override
  String get bdHelpCaptionReflog =>
      'The places HEAD has been are listed in order, so you can go back to D';

  @override
  String get bdHelpResetTitle => 'Reset';

  @override
  String get bdHelpResetWord =>
      'To reset is to put something back where it was.';

  @override
  String get bdHelpResetInGit =>
      'Moves the branch back to an earlier commit. The commits look deleted but stay in the reflog for a while. --soft keeps the changes staged, --keep protects your uncommitted work, and --hard throws that work away too.';

  @override
  String get bdHelpResetWhy =>
      'Use it to undo commits you haven\'t pushed yet. Don\'t use it on pushed commits: it disagrees with everyone else\'s history, so use revert. This app only uses the safe --soft and --keep.';

  @override
  String get bdHelpReflogTitle => 'Reflog';

  @override
  String get bdHelpReflogWord =>
      'Reflog is short for \'reference log\': a record of where a name pointed.';

  @override
  String get bdHelpReflogInGit =>
      'A record, kept only on this computer, of where HEAD and your branches pointed. Even after you undo a commit or delete a branch, you can usually find that point again for about 90 days.';

  @override
  String get bdHelpReflogWhy =>
      'When you think \'I made a mistake\', look at the reflog first. It exists only on this computer, not on the remote or another machine, and git cleans up old entries.';

  @override
  String get bdHistoryGraph => 'Graph';

  @override
  String get bdHistoryAllBranches => 'All branches';

  @override
  String get bdHelpCaptionGraphMerged =>
      'main and feature split apart and meet again at M (the hollow dot is a merge commit)';

  @override
  String get bdHelpCommitGraphTitle => 'Reading the commit graph';

  @override
  String get bdHelpCommitGraphWord =>
      'A graph is a picture made of dots and lines.';

  @override
  String get bdHelpCommitGraphInGit =>
      'Dots are commits and lines connect each commit to its parent. Newest is at the top. A line that splits is where a branch began; two lines that join are a merge. A hollow dot is a merge commit, and a dot with a ring is where you are now (HEAD).';

  @override
  String get bdHelpCommitGraphWhy =>
      'See at a glance where your branch left main and where merges happened. In a narrow window only six lines are drawn; any more overlap on the right-most one.';

  @override
  String get bdRecoveryTitle => 'Undo a mistake';

  @override
  String get bdRecoveryIntro => 'Most mistakes can be undone. Pick what fits.';

  @override
  String get bdRecoveryUndoCommit => 'Undo the last commit';

  @override
  String bdRecoveryUndoCommitWhy(String subject) {
    return 'Undoes only \"$subject\". Its changes stay staged.';
  }

  @override
  String bdRecoveryUndoCommitMessage(String subject) {
    return 'Undoes the commit \"$subject\". Its changes aren\'t deleted — they stay staged so you can fix them and commit again.';
  }

  @override
  String get bdRecoveryUndoCommitPushed =>
      'This commit is already on the remote. Undoing it here leaves it there, so pushing again needs a force push and your history no longer matches everyone else\'s. For a pushed commit, Revert in the History tab is safer.';

  @override
  String get bdRecoveryUndoCommitConfirm => 'Undo commit';

  @override
  String get bdRecoveryNoParent => 'The first commit can\'t be undone.';

  @override
  String get bdRecoveryStash => 'Set my changes aside for now';

  @override
  String get bdRecoveryStashWhy =>
      'Keeps them in a stash so you can bring them back later.';

  @override
  String get bdRecoveryHistory => 'Go back to an earlier state';

  @override
  String get bdRecoveryHistoryHint =>
      'Where HEAD has been. Even after undoing commits or deleting a branch, it usually stays for 90 days.';

  @override
  String get bdRecoveryNow => 'Now';

  @override
  String get bdRecoveryEmpty => 'Nothing recorded yet.';

  @override
  String get bdRecoveryKindCommit => 'Commit';

  @override
  String get bdRecoveryKindAmend => 'Amend';

  @override
  String get bdRecoveryKindCheckout => 'Switch';

  @override
  String get bdRecoveryKindReset => 'Reset';

  @override
  String get bdRecoveryKindMerge => 'Merge';

  @override
  String get bdRecoveryKindPull => 'Pull';

  @override
  String get bdRecoveryKindRebase => 'Rebase';

  @override
  String get bdRecoveryKindCherryPick => 'Cherry-pick';

  @override
  String get bdRecoveryKindRevert => 'Revert';

  @override
  String get bdRecoveryKindOther => 'Other';

  @override
  String get bdRecoveryGoBack => 'Go back here';

  @override
  String bdRecoveryGoBackMessage(String branch, String target) {
    return 'Moves $branch back to $target. The commits after it leave the branch but stay in the reflog. Your uncommitted work is kept, and if a file overlaps, nothing changes and git stops.';
  }

  @override
  String get bdRecoveryGoBackConfirm => 'Go back';

  @override
  String get bdRecoveryRescue => 'Create a branch here';

  @override
  String get bdDoneUndoCommit =>
      'Undid the last commit (its changes stay staged)';

  @override
  String bdDoneGoBack(String target) {
    return 'Went back to $target';
  }

  @override
  String bdDoneRescue(String name) {
    return 'Created branch $name';
  }

  @override
  String get bdHelpCherryPickTitle => 'Cherry-pick';

  @override
  String get bdHelpCherryPickWord =>
      'To cherry-pick is to pick only the best cherries — take just what you want.';

  @override
  String get bdHelpCherryPickInGit =>
      'Copies the change from one commit on another branch onto your current branch as a new commit. Same change, but a new commit (D\') with a different hash.';

  @override
  String get bdHelpCherryPickWhy =>
      'Handy for pulling one urgent fix from another branch. If you merge that branch later the same change arrives twice and can conflict — merging is still the default.';

  @override
  String bdConfirmTypeToContinue(String text) {
    return 'This can\'t be undone. Type $text to continue.';
  }

  @override
  String bdTagsDeleteRemoteReleaseDraft(String tag) {
    return '⚠️ $tag has a GitHub release. Deleting the tag makes GitHub turn that release into a draft (hidden) — the files stay but nobody can see them. To clean up the release too, use \'Roll back release\' in the tag menu.';
  }

  @override
  String bdTagsPushCiTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'these $count tags',
      one: 'this tag',
    );
    return 'Pushing $_temp0 creates releases';
  }

  @override
  String bdTagsPushCiMessage(String workflow, String tags) {
    return 'In this repository, pushing a tag makes $workflow build it and create a GitHub release: $tags. Old releases you deleted on purpose would come back. To remove them locally instead, use \'Delete\' in the tag menu.';
  }

  @override
  String get bdTagsPushAnyway => 'Push anyway';

  @override
  String bdTagsPushMismatchTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'These $count tags\' versions differ',
      one: 'This tag\'s version differs',
    );
    return '$_temp0 from the version file';
  }

  @override
  String bdTagsPushMismatchMessage(String file, String tags) {
    return 'The $file on the commit the tag points to has a different version (tag → file version): $tags. The tag may be on a commit from before the version bump. Pushing it makes the tag-triggered release CI stop at its version check. Bump the version first with the release wizard.';
  }

  @override
  String bdCiVersionMismatchMessage(String tag) {
    return 'CI stopped because tag $tag does not match the version file. The tag is on a commit before the version bump. Re-running gives the same result: make sure the version bump is on the default branch, then delete the tag and tag again.';
  }

  @override
  String get bdCiRetag => 'Delete the tag and tag again';

  @override
  String get bdCommonDelete => 'Delete';

  @override
  String get bdPrReviewTitle => 'Reviews and comments';

  @override
  String bdPrReviewShowAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get bdPrReviewShowLess => 'Show less';

  @override
  String get bdPrReviewApprove => 'Approve';

  @override
  String get bdPrReviewRequestChanges => 'Request changes';

  @override
  String get bdPrReviewComment => 'Comment';

  @override
  String get bdPrReviewOwnPr =>
      'You can\'t approve or request changes on your own PR, but you can comment.';

  @override
  String get bdPrReviewSend => 'Send';

  @override
  String get bdPrReviewBody => 'Message (Markdown)';

  @override
  String get bdPrReviewBodyOptional => 'Message (optional, Markdown)';

  @override
  String bdDonePrReview(int number) {
    return 'Review posted on #$number';
  }

  @override
  String bdAssetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count assets',
      one: '1 asset',
    );
    return '$_temp0';
  }

  @override
  String get bdAssetEmpty =>
      'No assets. Build outputs uploaded by CI appear here.';

  @override
  String bdAssetMeta(String size, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads',
      one: '1 download',
    );
    return '$size · $_temp0';
  }

  @override
  String get bdAssetUpload => 'Upload files';

  @override
  String get bdAssetDownload => 'Download';

  @override
  String get bdAssetReplace => 'Replace';

  @override
  String get bdAssetReplaceTitle => 'Replace files with the same name?';

  @override
  String bdAssetReplaceMessage(String names) {
    return '$names — anyone who already downloaded them will have a different file. Prefer releasing a new version.';
  }

  @override
  String bdAssetDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get bdAssetDeleteMessage =>
      'Removes this file from the release page. This can\'t be undone, and download links to it will break.';

  @override
  String bdDoneAssetDownloaded(String name) {
    return 'Downloaded $name';
  }

  @override
  String bdDoneAssetUploaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Uploaded $count files',
      one: 'Uploaded 1 file',
    );
    return '$_temp0';
  }

  @override
  String bdDoneAssetDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String bdSyncUpstreamCounts(String upstream, int ahead, int behind) {
    return '$upstream  ↑$ahead ↓$behind';
  }

  @override
  String bdSyncNoUpstream(String branch) {
    return '$branch has no remote branch to track';
  }

  @override
  String bdSyncOnOtherBranch(String branch) {
    return 'You\'re on $branch';
  }

  @override
  String bdSyncBehind(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits on the remote aren\'t pulled yet',
      one: '1 commit on the remote isn\'t pulled yet',
    );
    return '$_temp0. Pull first.';
  }

  @override
  String bdSyncAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits aren\'t pushed yet',
      one: '1 commit isn\'t pushed yet',
    );
    return '$_temp0.';
  }

  @override
  String bdSyncAheadPr(int count, String branch) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commits aren\'t pushed yet',
      one: '1 commit isn\'t pushed yet',
    );
    return '$_temp0. Pushing here puts them on $branch without a PR.';
  }

  @override
  String bdSyncDiverged(int behind, int ahead) {
    return 'Diverged from the remote: $behind to pull, $ahead to push.';
  }

  @override
  String bdSyncSameContent(int count) {
    return 'Files match the remote, but the commits don\'t ($count local). This happens when a PR is merged with squash or rebase and the old commits stay on your branch.';
  }

  @override
  String get bdSyncMatchRemote => 'Match remote';

  @override
  String bdSyncMatchRemoteTitle(String branch) {
    return 'Match $branch to the remote?';
  }

  @override
  String bdSyncMatchRemoteMessage(int count, String branch, String upstream) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count local commits',
      one: '1 local commit',
    );
    return 'Drops $_temp0 and moves $branch to $upstream. Files stay the same and uncommitted changes are kept. The dropped commits can be recovered with git reflog.';
  }

  @override
  String bdDoneMatchRemote(String branch) {
    return 'Matched $branch to the remote';
  }

  @override
  String bdSyncPushNoPrTitle(String branch) {
    return 'Push to $branch without a PR?';
  }

  @override
  String bdSyncPushNoPrMessage(int count, String branch) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count unpushed commits go',
      one: '1 unpushed commit goes',
    );
    return '$_temp0 straight to $branch without a PR. A protected branch will reject it. Moving the work to a branch and opening a PR is safer.';
  }

  @override
  String get bdWorktreesTitle => 'Worktrees';

  @override
  String get bdWorktreePill => 'worktree';

  @override
  String bdWorktreeHeldTooltip(String path) {
    return 'Checked out in $path';
  }

  @override
  String get bdWorktreeDetachedHead => 'Detached HEAD';

  @override
  String get bdWorktreeMainPill => 'Main';

  @override
  String get bdWorktreeOpenPill => 'Open here';

  @override
  String bdWorktreeChangesPill(int count) {
    return '$count changed';
  }

  @override
  String get bdWorktreeMissingPill => 'Missing';

  @override
  String get bdWorktreeLockedPill => 'Locked';

  @override
  String get bdWorktreeOpen => 'Open';

  @override
  String get bdWorktreeDetach => 'Release branch';

  @override
  String get bdWorktreeRemove => 'Remove';

  @override
  String get bdWorktreeClaudeWarning =>
      'A Claude Code session may be using this folder. Make sure the session has finished first.';

  @override
  String bdWorktreeHeldTitle(String branch) {
    return '$branch is checked out in another worktree';
  }

  @override
  String bdWorktreeHeldMessage(String path) {
    return 'Git lets only one worktree check out a branch at a time. $path is using this branch, so you can\'t switch to it here. Open that folder, or release the branch there (detached HEAD) and switch here.';
  }

  @override
  String get bdWorktreeDetachAndSwitch => 'Release and switch here';

  @override
  String bdWorktreeDetachTitle(String name) {
    return 'Release the branch in $name?';
  }

  @override
  String bdWorktreeDetachMessage(String path, String branch) {
    return '$path moves from $branch to a detached HEAD. Files and commits stay as they are, and $branch can then be checked out or deleted elsewhere.';
  }

  @override
  String bdWorktreeRemoveTitle(String name) {
    return 'Remove the $name worktree?';
  }

  @override
  String bdWorktreeRemoveMessage(String path) {
    return 'Deletes the folder $path. Branches and commits stay in the repository.';
  }

  @override
  String get bdWorktreeRemoveForceTitle => 'Delete uncommitted changes too?';

  @override
  String bdWorktreeRemoveForceMessage(String path, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uncommitted changes',
      one: '1 uncommitted change',
    );
    return '$path has $_temp0. They can\'t be recovered once removed.';
  }

  @override
  String bdWorktreeLockedMessage(String path) {
    return '$path is locked and can\'t be removed. Unlock it first with git worktree unlock.';
  }

  @override
  String get bdWorktreeDeleteBranchTitle =>
      'Remove the worktree and delete the branch?';

  @override
  String bdWorktreeDeleteBranchMessage(String branch, String path) {
    return '$branch is checked out in $path, so it can\'t be deleted as is. The worktree folder is removed first, then the branch.';
  }

  @override
  String bdWorktreeDeleteBranchDirty(String branch, String path, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count uncommitted changes',
      one: '1 uncommitted change',
    );
    return '$branch is checked out in $path, which has $_temp0. Open that folder, tidy it up, then delete again.';
  }

  @override
  String get bdWorktreePrune => 'Clean up missing folders';

  @override
  String bdDoneWorktreeRemoved(String name) {
    return 'Removed the $name worktree';
  }

  @override
  String bdDoneWorktreeDetached(String name) {
    return 'Released the branch in $name';
  }

  @override
  String get bdDoneWorktreePruned => 'Cleaned up worktree records';

  @override
  String bdCleanupWorktree(String name) {
    return 'Also removes the $name worktree';
  }

  @override
  String bdCleanupWorktreeBlocked(String name) {
    return 'Can\'t remove: the $name worktree has uncommitted changes or is locked';
  }

  @override
  String get bdEnvCustomPath => 'Custom';

  @override
  String get bdEnvSetPath => 'Set path';

  @override
  String bdEnvGitTooOld(String min) {
    return 'git $min or later is needed. Some commands may fail or be read wrongly.';
  }

  @override
  String bdEnvGhTooOld(String min) {
    return 'gh $min or later is needed. Older versions can\'t report login (gh auth status --json), so you show as logged out even when you aren\'t.';
  }

  @override
  String get bdEnvCopyDiagnostics => 'Copy diagnostics';

  @override
  String get bdEnvDiagnosticsCopied =>
      'Diagnostics copied. Paste them into your report.';

  @override
  String get bdEnvSearchPath => 'PATH used by the app';

  @override
  String bdDoneToolPath(String tool) {
    return 'Saved the $tool path';
  }

  @override
  String bdDoneToolPathReset(String tool) {
    return 'Searching PATH for $tool';
  }

  @override
  String get fdSecretsTooltip => 'Release secrets';

  @override
  String get fdSecretsTitle => 'Register release secrets';

  @override
  String get fdSecretsIntro =>
      'Registers the GitHub Actions secrets that the macOS release workflow uses for signing and notarization, through gh. Values are not stored in this app.';

  @override
  String get fdSecretsRepoLabel => 'Repository (owner/repo)';

  @override
  String get fdSecretsPickFolder => 'Read from a project folder';

  @override
  String get fdSecretsRefresh => 'Refresh registration status';

  @override
  String get fdSecretsRepoInvalid => 'Use the owner/repo form';

  @override
  String get fdSecretsFolderNoRemote =>
      'No GitHub remote (origin) found in that folder';

  @override
  String get fdSecretsGhMissing =>
      'GitHub CLI (gh) isn\'t installed. Install it in a terminal with:';

  @override
  String get fdSecretsGhNotLoggedIn =>
      'gh isn\'t signed in. Run this in a terminal:';

  @override
  String get fdSecretsListFailed =>
      'Couldn\'t read the registration status. Check the repository name and your access';

  @override
  String fdSecretStatusRegistered(String date) {
    return 'Registered · $date';
  }

  @override
  String get fdSecretStatusMissing => 'Not registered';

  @override
  String get fdSecretStatusUnknown => 'Unknown';

  @override
  String get fdSecretSet => 'Register';

  @override
  String get fdSecretOverwrite => 'Overwrite';

  @override
  String get fdSecretPickFile => 'Choose file…';

  @override
  String get fdSecretNoFile => 'No file chosen';

  @override
  String fdSecretFileLoaded(String name, int bytes) {
    return '$name · $bytes bytes';
  }

  @override
  String get fdSecretGenerate => 'Generate';

  @override
  String get fdSecretGenerated => 'A random value was generated (not shown)';

  @override
  String get fdSecretViaStdin =>
      'The value is passed on standard input, not as a command argument, so it never appears in the command log.';

  @override
  String get fdSecretIssueEmpty => 'Enter a value';

  @override
  String get fdSecretIssueEmail => 'Not an email address';

  @override
  String get fdSecretIssueTeamId =>
      'A Team ID is 10 uppercase letters or digits';

  @override
  String fdSecretSaved(String name) {
    return 'Registered $name';
  }

  @override
  String fdSecretFailed(String name) {
    return 'Couldn\'t register $name';
  }

  @override
  String fdSecretOverwriteTitle(String name) {
    return 'Overwrite $name?';
  }

  @override
  String get fdSecretOverwriteBody =>
      'This replaces the registered value with the new one. It can\'t be undone.';

  @override
  String get fdSecretHelpP12 =>
      'Choose the \'Developer ID Application\' certificate exported as .p12 from Keychain Access. The app registers it as base64.';

  @override
  String get fdSecretHelpP12Password =>
      'The password you set when exporting the .p12.';

  @override
  String get fdSecretHelpKeychain =>
      'A temporary keychain password CI uses only during the build. Any value works, so it can be generated for you.';

  @override
  String get fdSecretHelpAppleId => 'The Apple ID email used for notarization.';

  @override
  String get fdSecretHelpApplePassword =>
      'An app-specific password, not your account password.';

  @override
  String get fdSecretHelpTeamId =>
      'The 10-character Team ID from Membership details at developer.apple.com/account.';

  @override
  String get fdSecretOpenAppleId => 'Open appleid.apple.com';

  @override
  String get fdSecretOpenDeveloper => 'Open developer.apple.com/account';

  @override
  String get fdCommandBarEmpty => 'No commands run yet';

  @override
  String get fdHomeProjectTitle => 'Project';

  @override
  String get fdHomeProjectOpen => 'Open project';

  @override
  String get fdHomeProjectReload => 'Reload this project';

  @override
  String get fdHomeProjectDrop =>
      'Drop a Flutter project folder here, or press Open project';

  @override
  String fdHomeProjectNotFlutter(String path) {
    return 'Not a Flutter project: $path';
  }

  @override
  String get fdHomePlatformIos => 'iOS';

  @override
  String get fdHomePlatformAndroid => 'Android';

  @override
  String get fdHomeDevicesTitle => 'Devices';

  @override
  String get fdHomeDevicesRefresh => 'Refresh devices';

  @override
  String get fdHomeDevicesNone =>
      'No device is connected over USB. Plug in your phone, unlock it, then refresh';

  @override
  String get fdHomeLinkUsb => 'USB';

  @override
  String get fdHomeLinkWireless => 'Wireless';

  @override
  String get fdHomeBuildTitle => 'Build';

  @override
  String get fdHomeModeDebug => 'Debug';

  @override
  String get fdHomeModeRelease => 'Release';

  @override
  String get fdHomeTeamLabel => 'Apple Team ID';

  @override
  String get fdHomeTeamHelp =>
      'Passed only as a build argument — the project is not modified. Find it at developer.apple.com/account → Membership';

  @override
  String get fdHomeStepsTitle => 'Commands to run';

  @override
  String get fdHomeStepPrepare => 'Prepare';

  @override
  String get fdHomeStepBuild => 'Build';

  @override
  String get fdHomeStepInstall => 'Install';

  @override
  String get fdHomeStepLaunch => 'Launch';

  @override
  String get fdHomeStepRun => 'Run (hot reload)';

  @override
  String get fdHomeActionInstall => 'Build & install';

  @override
  String get fdHomeActionBuildRun => 'Build & run';

  @override
  String get fdHomeActionInstallOnly => 'Install only';

  @override
  String get fdHomeActionClean => 'Clean & get packages';

  @override
  String get fdHomeCleanHelp =>
      'flutter clean → flutter pub get. Worth trying when a build fails for no clear reason.';

  @override
  String get fdOptTitle => 'Build options';

  @override
  String get fdOptDefault => 'Defaults';

  @override
  String get fdOptFlavor => 'Flavor';

  @override
  String get fdOptFlavorHelp =>
      '--flavor. Only if the project defines flavors (Windows needs Flutter 3.47+)';

  @override
  String get fdOptFlavorInvalid =>
      'Start with a letter; letters, digits, _ and - only';

  @override
  String get fdOptHelp => 'Help';

  @override
  String get fdOptHelpLink =>
      'Opens the Flutter docs on setting up flavors for the selected target (Android, iOS, Windows …) in a browser';

  @override
  String get fdOptTarget => 'Entry point';

  @override
  String get fdOptTargetHelp => '-t. Empty means lib/main.dart';

  @override
  String get fdOptDefineFile => 'dart-define file';

  @override
  String get fdOptDefineFileHelp =>
      '--dart-define-from-file. Only the path is stored; the file is never read or saved';

  @override
  String get fdOptFileMissing => 'File not found';

  @override
  String get fdOptAppId => 'App ID (optional)';

  @override
  String get fdOptAppIdHelp =>
      'When the flavor changes the app ID, the ID to launch after installing (e.g. art.zoomon.app.dev)';

  @override
  String get fdOptExtra => 'Extra arguments';

  @override
  String get fdOptExtraHelp =>
      'e.g. --obfuscate --split-debug-info=build/symbols';

  @override
  String get fdOptPick => 'Choose file';

  @override
  String get fdOptClear => 'Clear options';

  @override
  String get fdHomeCleanDone =>
      'Cleaned and packages restored. Try building again.';

  @override
  String get fdHomeCleanFailed =>
      'Clean failed. Check the output in the Log tab.';

  @override
  String get fdHomeActionRun => 'Run debug';

  @override
  String get fdHomeActionCancel => 'Cancel';

  @override
  String get fdHomeActionStop => 'Stop';

  @override
  String get fdHomeHotReload => 'Hot reload';

  @override
  String get fdHomeHotRestart => 'Hot restart';

  @override
  String get fdHomeOutputTitle => 'Output';

  @override
  String get fdHomeCopyCommand => 'Copy command';

  @override
  String get fdBlockerNoProject => 'Open a Flutter project first';

  @override
  String get fdBlockerNoDevice => 'Connect and select a device';

  @override
  String get fdBlockerPlatformMissing =>
      'This project has no folder (ios/ or android/) for the selected device\'s platform';

  @override
  String get fdBlockerIosNeedsMac =>
      'Installing on an iPhone needs macOS and Xcode';

  @override
  String get fdBlockerWireless =>
      'This device is connected wirelessly. Use a USB cable — installs drop over wireless';

  @override
  String get fdBlockerDeveloperModeOff =>
      'Developer Mode is off on the iPhone. Turn it on in Settings → Privacy & Security → Developer Mode, then restart';

  @override
  String get fdBlockerAndroidUnauthorized =>
      'Approve this computer in the \'Allow USB debugging\' prompt on the phone';

  @override
  String get fdBlockerNeedsTeamId =>
      'Enter the Apple Team ID to sign iOS builds with';

  @override
  String get fdHintUseUsb =>
      'The connection dropped. Make sure the phone is on a USB cable, not wireless';

  @override
  String get fdHintUnlockDevice =>
      'The iPhone is locked. Unlock it and try again';

  @override
  String get fdHintDeveloperMode =>
      'Turn on Developer Mode on the iPhone: Settings → Privacy & Security → Developer Mode';

  @override
  String get fdHintSigning =>
      'A signing profile problem. Check the Team ID and that Xcode is signed in to your Apple account';

  @override
  String get fdHintTrustComputer => 'Tap \'Trust This Computer\' on the iPhone';

  @override
  String get fdHintNoAdb =>
      'adb wasn\'t found. Install the Android SDK platform-tools and add it to PATH';

  @override
  String fdHintMissingCommand(String command) {
    return 'The $command command wasn\'t found. Install it and make sure it is on PATH';
  }

  @override
  String get fdTabInstall => 'Run';

  @override
  String get fdTabDevices => 'Devices';

  @override
  String get fdTabSigning => 'Signing';

  @override
  String get fdTabDoctor => 'Doctor';

  @override
  String get fdTabLog => 'Log';

  @override
  String get fdBannerNextStep => 'Next step';

  @override
  String get fdBannerShowSteps => 'Show how to fix';

  @override
  String get fdDoctorRun => 'Check again';

  @override
  String get fdDoctorRunning => 'Checking…';

  @override
  String get fdDoctorNever => 'Not checked yet';

  @override
  String fdDoctorCollected(String time) {
    return 'Checked at $time';
  }

  @override
  String get fdDoctorAllGood => 'No problems found';

  @override
  String get fdSigningTeams => 'Signing team';

  @override
  String get fdSigningTeamsHelp =>
      'Teams of certificates whose private key is in your keychain. Tap one to sign with it';

  @override
  String get fdSigningNoTeams => 'No usable development certificate';

  @override
  String get fdSigningCerts => 'Development certificates';

  @override
  String get fdSigningProfiles => 'Profiles for this project';

  @override
  String get fdSigningNoProfiles =>
      'None yet — Xcode creates one on the first build';

  @override
  String get fdSigningShortLived => '7-day profile';

  @override
  String get fdSigningNoKey => 'No private key';

  @override
  String fdSigningDaysLeft(String days) {
    return '$days days left';
  }

  @override
  String get fdSigningExpired => 'Expired';

  @override
  String get fdSigningAndroid => 'Android release signing';

  @override
  String get fdSigningMacOnly => 'iOS signing checks run on macOS only';

  @override
  String get fdElevatedTitle => 'Running as administrator';

  @override
  String get fdElevatedBody =>
      'Builds with flutter (CMake) can fail when run as administrator. The app will close and reopen with normal permissions.';

  @override
  String get fdElevatedQuit => 'Close and reopen';

  @override
  String get fdLogClear => 'Clear log';

  @override
  String get fdOutputCopyAll => 'Copy all output';

  @override
  String get fdOutputCopied => 'Output copied';

  @override
  String get fdOutputViewer => 'Open in viewer';

  @override
  String get fdViewerPause => 'Pause updates (to select text)';

  @override
  String get fdViewerResume => 'Resume live updates';

  @override
  String fdViewerLines(Object count) {
    return '$count lines';
  }

  @override
  String get fdLogEmpty => 'No commands run yet';

  @override
  String get fdLogRunning => 'Running';

  @override
  String fdLogExit(String code) {
    return 'Exit code $code';
  }

  @override
  String fdCheckFlutterOk(String version) {
    return 'Flutter $version';
  }

  @override
  String fdCheckFlutterRunFail(String error) {
    return 'flutter ran but failed: $error';
  }

  @override
  String get fdCheckFlutterFail => 'flutter wasn\'t found';

  @override
  String fdCheckXcodeOk(String version) {
    return 'Xcode $version';
  }

  @override
  String get fdCheckXcodeFail => 'Xcode wasn\'t found';

  @override
  String fdCheckAdbOk(String version) {
    return 'adb $version';
  }

  @override
  String get fdCheckAdbWarn =>
      'adb wasn\'t found (needed to install on Android)';

  @override
  String fdCheckConnectionOk(String name) {
    return '$name: connected over USB';
  }

  @override
  String fdCheckConnectionFail(String name) {
    return '$name: connected wirelessly, not over USB';
  }

  @override
  String get fdCheckDeveloperModeOk => 'Developer Mode is on';

  @override
  String get fdCheckDeveloperModeFail => 'Developer Mode is off on the iPhone';

  @override
  String get fdCheckAndroidAuthOk => 'USB debugging approved';

  @override
  String get fdCheckAndroidAuthFail => 'USB debugging not approved';

  @override
  String fdCheckCertificateOk(String count) {
    return '$count development certificate(s) with a private key';
  }

  @override
  String get fdCheckCertificateFail =>
      'No usable Apple Development certificate';

  @override
  String fdCheckCertExpiryOk(String name, String days) {
    return '$name · $days days left';
  }

  @override
  String fdCheckCertExpiryWarn(String name, String days) {
    return '$name · expires in $days days';
  }

  @override
  String fdCheckCertExpiryFail(String name) {
    return '$name · expired';
  }

  @override
  String fdCheckTeamOk(String team) {
    return 'Signing team $team';
  }

  @override
  String get fdCheckTeamFail => 'No signing Team ID chosen';

  @override
  String fdCheckTeamWarn(String team) {
    return 'No certificate for team $team on this Mac';
  }

  @override
  String fdCheckProfileOk(String bundle, String days) {
    return '$bundle profile · $days days left';
  }

  @override
  String fdCheckProfileWarn(String bundle, String days) {
    return '$bundle profile expires soon ($days days left)';
  }

  @override
  String fdCheckProfileFail(String bundle) {
    return '$bundle profile expired';
  }

  @override
  String fdCheckProfileInfo(String bundle) {
    return 'No $bundle profile yet — it is created automatically on the first build';
  }

  @override
  String get fdCheckProfileShort =>
      'A 7-day profile from a free account. When it expires, build and install again';

  @override
  String get fdCheckAndroidSigningDebugKey =>
      'No keystore configured — signed with the debug key (fine for installing on your own device)';

  @override
  String get fdCheckAndroidSigningKeystore =>
      'Signed with the release keystore';

  @override
  String get fdCheckAndroidSigningMissing =>
      'The keystore file key.properties points to is missing';

  @override
  String get fdStepsWireless =>
      '1. Connect the iPhone to the Mac with a USB cable\n2. Unlock it and tap \'Trust This Computer\'\n3. Press Refresh devices and check the USB badge appears';

  @override
  String get fdStepsDeveloperMode =>
      '1. On the iPhone: Settings → Privacy & Security → Developer Mode\n2. Turn it on and restart\n3. After the restart, tap \'Turn On\' in the confirmation prompt';

  @override
  String get fdStepsAndroidAuth =>
      '1. Connect the phone over USB and unlock it\n2. Allow this computer in the \'Allow USB debugging\' prompt\n3. If no prompt appears, enable USB debugging in Developer options';

  @override
  String get fdStepsTeamId =>
      '1. Find the Team ID (10 characters) at developer.apple.com/account → Membership details\n2. Enter it in Apple Team ID under Build\n3. Or tap a team of your certificates in the Signing tab';

  @override
  String get fdStepsCertificate =>
      '1. Xcode → Settings → Accounts: sign in with your Apple ID\n2. Manage Certificates → + → add Apple Development\n3. Press Check again';

  @override
  String get fdStepsFlutterMissing =>
      '1. Install the Flutter SDK from flutter.dev\n2. Add flutter/bin to PATH (~/.zshrc)\n3. Reopen the app and press Check again';

  @override
  String get fdStepsFlutterMissingWindows =>
      '1. Install the Flutter SDK from flutter.dev\n2. Add the flutter\\bin folder to PATH, or pick flutter.bat with \"Set tool paths…\" above\n3. Press Check again';

  @override
  String get fdStepsXcodeMissing =>
      '1. Install Xcode from the App Store\n2. In a terminal run sudo xcode-select -s /Applications/Xcode.app\n3. Open Xcode once and accept the license';

  @override
  String get fdStepsAdbMissing =>
      '1. Install the Android SDK platform-tools (Android Studio SDK Manager)\n2. Add the platform-tools folder to PATH\n3. Press Check again';

  @override
  String get fdStepsAndroidKeystore =>
      '1. Check the storeFile path in android/key.properties\n2. If the file is gone, recreate the keystore or fix the path\n3. For personal installs you can drop key.properties — the debug key signs the build';

  @override
  String get fdStepsCertExpiry =>
      '1. Xcode → Settings → Accounts → Manage Certificates: create a new Apple Development certificate\n2. Press Check again';

  @override
  String get fdHomeOpenVsCode => 'Open in VS Code';

  @override
  String get fdVscodeNotFound => 'VS Code wasn\'t found';

  @override
  String get fdVscodeDownload => 'Get it';

  @override
  String get fdVscodeOpenFailed => 'Couldn\'t open VS Code';

  @override
  String get fdSecretFileTitle => 'Register from a file';

  @override
  String get fdSecretFileHelp =>
      'Registers every entry of a NAME=value (.env) file with gh secret set -f. The app doesn\'t keep the values — it only shows the names; gh reads the file itself.';

  @override
  String get fdSecretFileEmpty => 'No NAME=value entries found';

  @override
  String fdSecretFileUnknown(String names) {
    return 'Entries that aren\'t release secrets are registered too: $names';
  }

  @override
  String fdSecretFileMissing(String names) {
    return 'Release secrets not in the file: $names';
  }

  @override
  String get fdSecretFileRegister => 'Register file';

  @override
  String fdSecretFileConfirmTitle(int count) {
    return 'Register $count secrets?';
  }

  @override
  String fdSecretFileSaved(int count) {
    return 'Registered $count secrets';
  }

  @override
  String get fdSecretFileFailed => 'Couldn\'t register from the file';

  @override
  String get fdToolPathsOpen => 'Set tool paths…';

  @override
  String get fdToolPathsTitle => 'Tool paths';

  @override
  String get fdToolPathsHelp =>
      'Point the app at tools it can\'t find on PATH. The choice is saved and used the next time too. Pick the executable file, not the folder.';

  @override
  String get fdToolPathNotFound => 'Not found';

  @override
  String get fdToolPathChoose => 'Locate…';

  @override
  String get fdToolPathAuto => 'Automatic';

  @override
  String get fdToolPathCustom => 'Custom';

  @override
  String get fdToolPathFlutter => 'flutter';

  @override
  String get fdToolPathAdb => 'adb (Android SDK platform-tools)';

  @override
  String get fdHomeDevicesCauses => 'Possible reasons no device shows up';

  @override
  String get fdStepsNoDevice =>
      '1. Connect the phone with a USB cable (a charge-only cable won\'t work)\n2. Unlock it, then tap \'Trust This Computer\' on an iPhone or \'Allow USB debugging\' on Android\n3. Press refresh above';

  @override
  String get fdHomeThisMac => 'This Mac';

  @override
  String get fdHomeThisPc => 'This PC';

  @override
  String get fdHomeLinkLocal => 'This computer';

  @override
  String get fdHomePlatformMacos => 'macOS';

  @override
  String get fdHomePlatformWindows => 'Windows';

  @override
  String get fdHintCocoapods =>
      'CocoaPods is missing, so the macOS app couldn\'t be built';

  @override
  String get fdHintVisualStudio =>
      'Visual Studio\'s \'Desktop development with C++\' workload is missing, so the Windows app couldn\'t be built';

  @override
  String get fdHintRestartApp =>
      'The build failed because the build environment wasn\'t ready (plugin links not found). Closing and reopening the app fixes it';

  @override
  String get fdHintStaleBuildCache =>
      'The Windows build failed because a build cache from an older Visual Studio is left over (it happens after switching Visual Studio versions). Cleaning fixes it';

  @override
  String get fdStepsStaleBuildCache =>
      '1. Press \'Clean and re-fetch packages\' below (it deletes the build folder and fetches packages again)\n2. Build again';

  @override
  String get fdRestartAppButton => 'Close and reopen';

  @override
  String get fdHomeActionBuildOnly => 'Build only';

  @override
  String get fdHomeActionRunOnly => 'Run only';

  @override
  String get fdHomeRunOnlyNeedsBuild => 'No release build to run. Build first';

  @override
  String get fdGitTitle => 'Git';

  @override
  String get fdTabGit => 'Git';

  @override
  String get fdTitleMenuTooltip =>
      'Recent projects, open a folder, dock the window';

  @override
  String get fdMenuRecent => 'Recent projects';

  @override
  String get fdMenuRecentEmpty => 'No project opened yet';

  @override
  String get fdMenuOpenFolder => 'Open another folder…';

  @override
  String get fdMenuDockRight => 'Dock to the right edge';

  @override
  String get fdMenuDockLeft => 'Dock to the left edge';

  @override
  String get fdGitNotRepo => 'This project folder is not a git repository';

  @override
  String get fdGitChipUpToDate => '✓ Up to date';

  @override
  String fdGitChipBehind(int count) {
    return '↓ $count to pull';
  }

  @override
  String fdGitChipAhead(int count) {
    return '↑ $count ahead';
  }

  @override
  String get fdGitChipNoUpstream => 'No upstream';

  @override
  String get fdGitChipDirty => '● Changes';

  @override
  String get fdGitWorktree => 'Worktree';

  @override
  String get fdGitWorktreeHelp =>
      'Choosing another worktree opens the same project in that folder. No files are changed';

  @override
  String get fdGitDetached => 'Detached HEAD';

  @override
  String get fdGitUpToDate => 'Up to date with the remote';

  @override
  String fdGitAhead(int count) {
    return '$count ahead of the remote';
  }

  @override
  String fdGitBehind(int count) {
    return '$count behind the remote';
  }

  @override
  String get fdGitNoUpstream => 'No upstream branch';

  @override
  String get fdGitDirty => 'Uncommitted changes';

  @override
  String get fdGitNoRemote => 'No remote';

  @override
  String get fdGitOpenRemote => 'Open the remote repository in a browser';

  @override
  String get fdGitFetch => 'Fetch';

  @override
  String get fdGitPull => 'Pull';

  @override
  String get fdGitPullHelp =>
      'git pull --ff-only — fast-forwards only, never merges';

  @override
  String get fdGitPullBlockedDirty =>
      'Not pulling: there are uncommitted changes';

  @override
  String get fdGitPullBlockedDiverged =>
      'Local and remote have diverged. Merge in a terminal';

  @override
  String get fdGitPullBlockedNoUpstream => 'This branch has no upstream';

  @override
  String get fdGitPullBlockedUpToDate => 'Nothing to pull (fetch first)';

  @override
  String get fdGitFetchDone => 'Fetched';

  @override
  String get fdGitPullDone => 'Pulled';

  @override
  String get fdGitFailed =>
      'Failed. See the output in the Log tab. If credentials are needed, sign in once in a terminal';

  @override
  String get fdStepsCocoapods =>
      '1. Run brew install cocoapods in a terminal\n2. Build again';

  @override
  String get fdCheckWindowsDevModeOk =>
      'Windows Developer Mode is on (plugin links can be created)';

  @override
  String get fdCheckWindowsDevModeWarn =>
      'Windows Developer Mode is off (builds can fail because plugin links can\'t be created)';

  @override
  String fdCheckVisualStudioOk(String version) {
    return 'Visual Studio $version (C++ tools found)';
  }

  @override
  String get fdCheckVisualStudioFail =>
      'Visual Studio\'s \'Desktop development with C++\' is missing (needed to build the Windows app)';

  @override
  String get fdStepsWindowsDevMode =>
      '1. Open Windows Settings and search for \'For developers\'\n2. Turn on \'Developer Mode\'\n3. Press Check again';

  @override
  String get fdStepsVisualStudio =>
      '1. Install Visual Studio 2022 (Community is fine)\n2. In the installer pick \'Desktop development with C++\'\n3. Build again';

  @override
  String fdBranchChangedWhileRunning(String branch) {
    return 'The branch changed to $branch while a build is running. The build continues with the previous files.';
  }

  @override
  String get fdDoctorStale =>
      'The branch changed. These results are from the previous branch — run the check again.';

  @override
  String get fdOperationInProgress =>
      'A merge or rebase is in progress. Build results are unreliable while conflicts exist.';

  @override
  String get statusRunning => 'Running';

  @override
  String get statusFailed => 'Failed';

  @override
  String get statusDone => 'Done';

  @override
  String get statusAttention => 'Needs attention';

  @override
  String statusUnsaved(int count) {
    return 'Unsaved $count';
  }

  @override
  String statusLineColumn(int line, int column) {
    return 'Ln $line, Col $column';
  }

  @override
  String statusTerminals(int count) {
    return 'Terminals $count';
  }

  @override
  String get sidebarRunner => 'Runner';

  @override
  String get sidebarMoveRight => 'Move sidebar to the right';

  @override
  String get sidebarMoveLeft => 'Move sidebar to the left';

  @override
  String get panelMoveLeft => 'Move this panel to the left';

  @override
  String get panelMoveRight => 'Move this panel to the right';

  @override
  String get settingsPanelPlaces => 'Panel positions';

  @override
  String get settingsPanelPlacesHelp =>
      'Drag a panel header or tab, or press its arrow, to move it left or right. The editor and terminal always stay in the center.';

  @override
  String get settingsPanelPlacesReset => 'Restore default positions';

  @override
  String get settingsSidebarSide => 'Sidebar position';

  @override
  String get settingsSidebarLeft => 'Left';

  @override
  String get settingsSidebarRight => 'Right';

  @override
  String get noticesTitle => 'Notifications';

  @override
  String get noticesClear => 'Clear all';

  @override
  String get noticesEmpty =>
      'No notifications yet.\nFailures, warnings and completed tasks collect here until you quit the app.';

  @override
  String noticesUnread(int count) {
    return 'Unread: $count';
  }

  @override
  String get noticeFailure => 'Failed';

  @override
  String get noticeWarning => 'Warning';

  @override
  String get noticeDone => 'Done';

  @override
  String noticeCount(int count) {
    return '$count times';
  }

  @override
  String get noticeShowDetail => 'Show output';

  @override
  String get noticeHideDetail => 'Hide output';

  @override
  String get noticeRemove => 'Remove this notification';

  @override
  String get sidebarEmpty => 'Choose a panel in the sidebar';

  @override
  String get panelGit => 'Git';

  @override
  String get panelExplorer => 'Explorer';

  @override
  String get panelEditor => 'Editor';

  @override
  String get panelTerminal => 'Terminal';

  @override
  String get settingsSectionEditor => 'Editor';

  @override
  String get settingsEditorEmbedded => 'Use built-in editor';

  @override
  String get settingsEditorEmbeddedHelp =>
      'When off, there is no editor panel and files open in external VS Code.';

  @override
  String startNotARepositoryHasRepos(String path) {
    return '\"$path\" is not a git repository. Pick one of the repositories inside it.';
  }

  @override
  String startInitUnsafe(String path) {
    return '\"$path\" is not a safe place to create a repository (home, Desktop, Documents, system folders…). Open a project folder instead.';
  }

  @override
  String get initRepoTitle => 'Create a git repository?';

  @override
  String initRepoBody(String path) {
    return 'A new repository will be created in this folder:\n$path';
  }

  @override
  String get initRepoCommand => 'Command to run';

  @override
  String get initRepoGitignore => 'Create a Flutter .gitignore';

  @override
  String get initRepoNoCommit =>
      'No first commit is made. Commit your changes in the Git & GitHub panel.';

  @override
  String get initRepoConfirm => 'Create repository';

  @override
  String get chooseRepoTitle => 'Choose a repository';

  @override
  String chooseRepoBody(String path) {
    return 'There are several repositories inside \"$path\".';
  }

  @override
  String get explorerRefresh => 'Refresh tree';

  @override
  String explorerQuickOpenTooltip(String shortcut) {
    return 'Open by file name ($shortcut)';
  }

  @override
  String get quickOpenHint => 'Type part of a file name';

  @override
  String get quickOpenNoMatch => 'No matching files';

  @override
  String get quickOpenLoading => 'Reading the file list…';

  @override
  String get terminalCloseTooltip => 'Close terminal';

  @override
  String terminalStartError(String error) {
    return 'Couldn\'t start the shell: $error';
  }

  @override
  String terminalExited(String shell, int code) {
    return '$shell exited (code $code)';
  }

  @override
  String get terminalRestart => 'Restart';

  @override
  String get terminalNoShells => 'No shell was found';

  @override
  String get terminalNew => 'New terminal';

  @override
  String get terminalEmpty => 'No terminal is open';

  @override
  String get terminalEmptyHint => 'Click + to open a new terminal';

  @override
  String get settingsSectionTerminal => 'Terminal';

  @override
  String get settingsTerminalScheme => 'Terminal color scheme';

  @override
  String get settingsTerminalFontSize => 'Font size';

  @override
  String get settingsTerminalScrollback => 'Scrollback lines';

  @override
  String get settingsTerminalHelp =>
      'Color scheme and font size apply immediately; scrollback applies to new terminal tabs.';

  @override
  String get panelClose => 'Close panel';

  @override
  String get findNoResults => 'No results';

  @override
  String findCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get findToggleReplace => 'Show/hide replace';

  @override
  String get findHint => 'Find';

  @override
  String get findMatchCase => 'Match case';

  @override
  String get findRegex => 'Regular expression';

  @override
  String get findPrevious => 'Previous (Shift+Enter)';

  @override
  String get findNext => 'Next (Enter)';

  @override
  String get findClose => 'Close find (Esc)';

  @override
  String get findReplaceHint => 'Replace with';

  @override
  String get findReplaceOne => 'Replace';

  @override
  String get findReplaceAll => 'Replace all';

  @override
  String get editorFileGone => 'This file has disappeared from disk.';

  @override
  String get editorFileChanged =>
      'The file on disk has changed. Saving will overwrite those edits.';

  @override
  String get editorCloseTab => 'Close tab';

  @override
  String get editorLeaveAsIs => 'Leave as is';

  @override
  String get editorReloadDiscard => 'Reload (discard my edits)';

  @override
  String get editorKeepMine => 'Keep my edits';

  @override
  String editorSavePromptTitle(String name) {
    return 'Save $name?';
  }

  @override
  String get editorSavePromptBody => 'There are unsaved changes.';

  @override
  String get editorDontSave => 'Don\'t save';

  @override
  String get commonSave => 'Save';

  @override
  String get editorZoomHint =>
      'Ctrl+scroll or Ctrl +/- to resize text · click for 100%';

  @override
  String get editorFoldAll => 'Fold all';

  @override
  String get editorUnfoldAll => 'Unfold all';

  @override
  String messageFileTooLarge(String name) {
    return 'Files over 2MB are not opened: $name';
  }

  @override
  String messageNotUtf8Open(String name) {
    return 'Not a text (UTF-8) file, can\'t open: $name';
  }

  @override
  String messageReadFailed(String error) {
    return 'Couldn\'t read the file: $error';
  }

  @override
  String messageSaveFailed(String error) {
    return 'Couldn\'t save: $error';
  }

  @override
  String get messageDiskChangedSaveBlocked =>
      'The file on disk has changed. Before saving, choose \"Reload\" or \"Keep my edits\".';

  @override
  String messageChangedNotUtf8(String name) {
    return '$name changed on disk but is not a text (UTF-8) file, so it was not reloaded.';
  }

  @override
  String messageChangedReloaded(String name) {
    return '$name changed on disk and was reloaded.';
  }

  @override
  String messageReloadedFromDisk(String name) {
    return 'Reloaded $name from disk.';
  }

  @override
  String get messageNotUtf8Reload =>
      'Not a text (UTF-8) file, so it was not reloaded.';

  @override
  String get languagePlain => 'Text';

  @override
  String get editorOpenFromExplorer =>
      'Files you open in the explorer appear here';

  @override
  String get editorSaveTooltip => 'Save (⌘/Ctrl+S)';

  @override
  String get messageFormatted => 'Formatted';

  @override
  String get messageAlreadyFormatted => 'Already formatted';

  @override
  String get formatNoDart =>
      'dart command not found. Make sure the Flutter SDK bin folder is on your PATH.';

  @override
  String formatTempWriteFailed(String error) {
    return 'Couldn\'t write a temp file: $error';
  }

  @override
  String get formatFailed => 'Couldn\'t format.';

  @override
  String formatFailedDetail(String detail) {
    return 'Couldn\'t format: $detail';
  }

  @override
  String formatJsonInvalid(String detail) {
    return 'Invalid JSON, couldn\'t format: $detail';
  }

  @override
  String get editorFormat => 'Format (Ctrl+Alt+L)';

  @override
  String get explorerTabFiles => 'Files';

  @override
  String get explorerTabProblems => 'Problems';

  @override
  String explorerProblemsTooltip(String shortcut) {
    return 'Problems ($shortcut)';
  }

  @override
  String problemsSummary(int errors, int warnings) {
    return '$errors errors · $warnings warnings';
  }

  @override
  String get problemsAnalyzing => 'Analyzing…';

  @override
  String get problemsAnalyze => 'Analyze again (dart analyze)';

  @override
  String get problemsClear => 'Clear list';

  @override
  String get problemsEmpty =>
      'No problems.\nErrors and warnings show up here when you build, run, or save a Dart file.';

  @override
  String quickOpenGoToLine(int line) {
    return 'Go to line $line';
  }

  @override
  String get quickOpenNoSymbols => 'No matching symbols (type a name after #)';

  @override
  String get quickOpenSymbolHint =>
      'File name · @ symbols in this file · # project symbols · : line number';

  @override
  String messageNoDefinition(String word) {
    return 'No definition found for \'$word\'';
  }

  @override
  String get messageNoDefinitionHere =>
      'There is no name at the cursor to look up';

  @override
  String get messageNoCompanion =>
      'No companion file (axaml ↔ cs, code ↔ test, header ↔ implementation)';

  @override
  String get messageNoChanges => 'No changes since the last commit';

  @override
  String messageRenamed(String name, int count, int files) {
    return 'Renamed to \'$name\': $count places in $files files (open tabs are not saved yet)';
  }

  @override
  String get messageRenameUnavailable =>
      'Can\'t rename here (no language server, or not a renamable name)';

  @override
  String messageRenameFailed(String error) {
    return 'Couldn\'t write a file while renaming: $error';
  }

  @override
  String get settingsLanguageServers => 'Use language servers';

  @override
  String get settingsLanguageServersNote =>
      'Dart, C#, and TypeScript language servers give live errors, go to definition, hover, code completion (Ctrl+Space), and rename (F2). A server starts the first time you open a file while that language\'s runner is shown.';

  @override
  String get renameTitle => 'Rename symbol';

  @override
  String get renameHint => 'New name';

  @override
  String get renameGo => 'Rename';

  @override
  String lspReady(String name) {
    return '$name language server ready';
  }

  @override
  String lspStarting(String name) {
    return 'Starting the $name language server…';
  }

  @override
  String lspFailed(String name, String error) {
    return 'The $name language server stopped: $error';
  }

  @override
  String lspMissing(String name, String hint) {
    return 'No $name language server. Install: $hint';
  }

  @override
  String lspMissingShort(String name) {
    return 'No $name server';
  }

  @override
  String get settingsSectionLanguageServers => 'Language servers';

  @override
  String get lspSetupIntro =>
      'Servers behind the editor\'s live errors, go to definition, completion, and rename. Only servers used by the runners of the open project are shown. The app doesn\'t install anything itself — copy the command or run it in the terminal.';

  @override
  String get lspSetupNone =>
      'No runner here uses a language server. Open a Flutter, Avalonia, or Node project to see them.';

  @override
  String get lspSetupDisabled =>
      '\"Use language servers\" is off in the editor settings, so no server is started.';

  @override
  String get lspSetupRecheck => 'Check again';

  @override
  String get lspSetupRecheckTooltip =>
      'Restart the servers and check what\'s installed again';

  @override
  String get lspSetupChecking => 'Checking…';

  @override
  String get lspSetupReadyChip => 'Ready to use';

  @override
  String get lspSetupMissingChip => 'Needs install';

  @override
  String get lspSetupRunning => 'Running';

  @override
  String get lspSetupStarting => 'Starting';

  @override
  String lspSetupFailed(String error) {
    return 'Stopped: $error';
  }

  @override
  String get lspSetupToolMissing => 'Not found';

  @override
  String get lspSetupToolOptional => 'Not found (not needed)';

  @override
  String get lspSetupBrowse => 'Choose the executable';

  @override
  String get lspSetupClearPath => 'Clear the chosen path';

  @override
  String get lspSetupCopy => 'Copy';

  @override
  String get lspSetupCopied => 'Command copied';

  @override
  String get lspSetupRunInTerminal => 'Install (in terminal)';

  @override
  String get lspSetupTerminalUnavailable =>
      'Couldn\'t open a terminal. Copy the command and run it yourself.';

  @override
  String get lspSetupAfterInstall =>
      'When the install finishes, press \"Check again\".';

  @override
  String get lspHintDartWithFlutter =>
      'Dart comes with the Flutter SDK. Install Flutter, or choose bin/dart in the Flutter SDK.';

  @override
  String get lspHintNeedDotnet =>
      'Install the .NET SDK first (dotnet.microsoft.com/download).';

  @override
  String lspHintCsharpPinned(String major) {
    return 'The latest csharp-ls needs the .NET 11 SDK. The command pins the last version that runs on the .NET $major SDK.';
  }

  @override
  String lspHintDotnetTooOld(String major) {
    return 'No csharp-ls runs on the .NET $major SDK. Install .NET 8 or later.';
  }

  @override
  String get lspHintDotnetPathWarning =>
      'If the install warns that the tools directory isn\'t on PATH, that\'s fine. The app looks in that folder itself.';

  @override
  String get lspHintNeedNode => 'Install Node.js first (nodejs.org).';

  @override
  String get lspHintTsNative =>
      'TypeScript 7 and later include a language server (tsc --lsp), so typescript-language-server isn\'t needed.';

  @override
  String get lspHintTsNeedsServer =>
      'TypeScript 6 and earlier need typescript-language-server as well.';

  @override
  String get lspStatusHelp => 'Click for install help';

  @override
  String get editorCmdDefinition => 'Go to definition';

  @override
  String get editorCmdRename => 'Rename…';

  @override
  String get editorCmdComplete => 'Suggest completions';

  @override
  String get editorCmdOutline => 'File outline…';

  @override
  String get editorCmdCompanion => 'Open companion file';

  @override
  String get editorCmdGoToLine => 'Go to line…';

  @override
  String get editorCmdCut => 'Cut';

  @override
  String get editorCmdCopy => 'Copy';

  @override
  String get editorCmdPaste => 'Paste';

  @override
  String get editorCmdSelectAll => 'Select all';

  @override
  String get editorCmdFind => 'Find';

  @override
  String get editorCmdReplace => 'Replace';

  @override
  String get editorCmdComment => 'Toggle comment';

  @override
  String get editorCmdDuplicate => 'Duplicate line down';

  @override
  String get editorCmdDuplicateUp => 'Duplicate line up';

  @override
  String get editorCmdMoveUp => 'Move line up';

  @override
  String get editorCmdMoveDown => 'Move line down';

  @override
  String get editorCmdFormat => 'Format file';

  @override
  String get editorCmdNextChange => 'Next change';

  @override
  String get editorCmdPreviousChange => 'Previous change';

  @override
  String get editorCmdShowChange => 'Show change on this line';

  @override
  String get editorWhySaveFirst => 'Save the file first';

  @override
  String get editorWhyNoServer => 'No language server';

  @override
  String get editorWhyNoChanges => 'No changes';

  @override
  String get editorWhyNotChangedLine => 'Line not changed';

  @override
  String get editorWhyNoCompanion => 'No companion file';

  @override
  String get editorWhyNoComment => 'No comments in this format';

  @override
  String get editorWhyNoFormat => 'Dart and JSON only';

  @override
  String editorOutlineTooltip(String shortcut) {
    return 'File outline ($shortcut)';
  }

  @override
  String editorCompanionTooltip(String shortcut) {
    return 'Open companion file ($shortcut)';
  }

  @override
  String editorDefinitionsTitle(String word, int count) {
    return '$count definitions of \'$word\'';
  }

  @override
  String changePeekTitle(int line, int index, int count) {
    return 'Change at line $line ($index/$count)';
  }

  @override
  String get changePrev => 'Previous';

  @override
  String get changeNext => 'Next';

  @override
  String get changeRevert => 'Revert';

  @override
  String get settingsHotReloadOnSave => 'Hot reload on save';

  @override
  String get settingsHotReloadOnSaveNote =>
      'While flutter run is running in Flutter Runner, saving a Dart file of that project hot reloads it.';

  @override
  String get settingsAnalyzeOnSave => 'Analyze on save';

  @override
  String get settingsAnalyzeOnSaveNote =>
      'Saving a Dart file runs dart analyze on its project and refreshes the problem list and line marks.';

  @override
  String get editorGoToLineTitle => 'Go to Line';

  @override
  String editorGoToLineHint(int total) {
    return 'Line or line:column (1–$total)';
  }

  @override
  String get editorGoToLineGo => 'Go';

  @override
  String get editorGoToLineInvalid => 'Enter a line number (e.g. 42 or 42:7)';

  @override
  String get explorerTabSearch => 'Search';

  @override
  String explorerSearchTooltip(String shortcut) {
    return 'Search in project ($shortcut)';
  }

  @override
  String get searchQueryHint => 'Search in project';

  @override
  String get searchReplaceHint => 'Replace with';

  @override
  String get searchMatchCase => 'Match case';

  @override
  String get searchWholeWord => 'Whole word';

  @override
  String get searchRegex => 'Regular expression (\$1 for groups)';

  @override
  String get searchToggleReplace => 'Show/hide replace';

  @override
  String get searchReplaceAll => 'Replace all';

  @override
  String get searchReplaceConfirmTitle => 'Replace all?';

  @override
  String searchReplaceConfirmBody(int count, int files, String replacement) {
    return 'Replaces $count matches in $files files with \"$replacement\".\n\nFiles open in the editor change in the editor only (unsaved, can be undone). Other files are saved to disk right away.';
  }

  @override
  String searchReplaceDone(int count, int files) {
    return 'Replaced $count matches in $files files';
  }

  @override
  String searchReplaceSkipped(int n, String names) {
    return 'Could not change $n files: $names';
  }

  @override
  String get searchSearching => 'Searching…';

  @override
  String searchInvalidRegex(String error) {
    return 'Invalid regular expression: $error';
  }

  @override
  String get searchNoResults => 'No results';

  @override
  String searchSummary(int count, int files) {
    return '$count results in $files files';
  }

  @override
  String searchTruncated(int count) {
    return 'Too many results — showing the first $count';
  }

  @override
  String get editorEdit => 'Edit';

  @override
  String get editorPreview => 'View';

  @override
  String markdownImage(String alt) {
    return '(image: $alt)';
  }

  @override
  String get markdownImageUnavailable => '(image unavailable)';

  @override
  String get settingsFormatOnSave => 'Format on save';

  @override
  String get settingsFormatOnSaveNote =>
      'Formats Dart, JSON and ARB files just before saving. If a syntax error prevents formatting, the file is still saved.';

  @override
  String get settingsIndentGuides => 'Indent guides';

  @override
  String get settingsIndentGuidesNote =>
      'Draws vertical lines in a different color per depth so you can match blocks. Accurate with monospace fonts.';

  @override
  String get panelResizeHandle => 'Resize panel (double-click to reset)';

  @override
  String get messageHeadChangedPrefix =>
      'The branch changed — open files were updated';

  @override
  String messageHeadReloaded(int count) {
    return '$count reloaded';
  }

  @override
  String messageHeadClosed(int count) {
    return '$count tab(s) closed (not on this branch)';
  }

  @override
  String messageHeadKept(int count) {
    return '$count file(s) left as is because you were editing them (choose in the tab\'s banner)';
  }

  @override
  String get quitUnsavedTitle => 'You have unsaved changes';

  @override
  String quitUnsavedBody(int count, String names) {
    return '$count file(s) have unsaved changes: $names';
  }

  @override
  String get quitSaveAndExit => 'Save all and quit';

  @override
  String get quitDiscardAndExit => 'Quit without saving';

  @override
  String get quitSaveFailed =>
      'Quit was cancelled because some files could not be saved';

  @override
  String get dockAvaloniaTitle => 'Avalonia Runner';

  @override
  String get avShape => 'Avalonia app';

  @override
  String get avNoSolution => 'No solution';

  @override
  String avReadFailed(String reason) {
    return 'Couldn\'t read the project files: $reason';
  }

  @override
  String get avTabRun => 'Run';

  @override
  String get avTabLog => 'Log';

  @override
  String get avActionLabel => 'Action';

  @override
  String get avAppLabel => 'App project';

  @override
  String get avActionRun => 'Run';

  @override
  String get avActionBuild => 'Build';

  @override
  String get avActionTest => 'Test';

  @override
  String get avActionPublishAot => 'Publish AOT';

  @override
  String get avActionAotRun => 'Publish AOT and run';

  @override
  String get avActionPublishAotShort => 'AOT';

  @override
  String get avActionAotRunShort => 'AOT run';

  @override
  String get avActionClean => 'Clean';

  @override
  String get avOptionsTitle => 'Options';

  @override
  String get avOptDebug => 'Build as Debug (off = Release)';

  @override
  String get avRidField => 'Runtime identifier (empty = this computer)';

  @override
  String get avAotDirField => 'AOT publish folder';

  @override
  String get avExtraArgs => 'Extra arguments';

  @override
  String get avCommandsTitle => 'Commands to run';

  @override
  String get avStepDotnet => 'dotnet';

  @override
  String get avStepLaunch => 'Launch app';

  @override
  String get avStop => 'Stop';

  @override
  String get avCancel => 'Cancel';

  @override
  String get avPathNote =>
      'The Visual Studio Installer folder is added to PATH so the AOT link step can find vswhere.';

  @override
  String get avBlockNoApp =>
      'No Avalonia app project (csproj) was found in this folder.';

  @override
  String get avBlockNoSolution =>
      'Tests can only run in a folder that has a solution file (.slnx/.sln).';

  @override
  String get avHintAotLinker =>
      'The NativeAOT linker tools weren\'t found. Install “Desktop development with C++” in Visual Studio, and put the folder with vswhere.exe on PATH or in the tool paths.';

  @override
  String get avHintSdk =>
      'The installed .NET SDK doesn\'t match what this project needs. Check global.json and `dotnet --list-sdks`.';

  @override
  String get avHintFileLocked =>
      'Another process is using the output files. Close the running app and try again.';

  @override
  String get avHintRestore =>
      'NuGet packages couldn\'t be downloaded. Check your network and try again.';

  @override
  String get avHintRid =>
      'The runtime identifier (RID) doesn\'t fit. Set one for this computer (for example win-x64 or osx-arm64) in the options.';

  @override
  String avHintMissingCommand(String name) {
    return 'Couldn\'t find “$name”. Check that the .NET SDK is installed, or set it in the tool paths.';
  }

  @override
  String get avChecksTitle => 'Environment check';

  @override
  String get avChecksStale => 'The branch changed — check again.';

  @override
  String get avRecheck => 'Check again';

  @override
  String avCheckDotnetOk(String version) {
    return '.NET SDK $version';
  }

  @override
  String get avCheckDotnetFail => 'Couldn\'t find the .NET SDK (dotnet)';

  @override
  String avCheckProjectOk(String count) {
    return '$count Avalonia app project(s)';
  }

  @override
  String get avCheckProjectFail => 'No Avalonia app project found';

  @override
  String avCheckSolutionOk(String name) {
    return 'Solution $name';
  }

  @override
  String get avCheckSolutionWarn => 'No solution file, so tests can\'t run';

  @override
  String get avCheckAotOk => 'AOT link tools (vswhere) are available';

  @override
  String get avCheckAotWarn =>
      'vswhere.exe wasn\'t found — AOT publish may fail at the link step';

  @override
  String avSummaryRunning(String action) {
    return '$action…';
  }

  @override
  String avSummaryFailed(String action) {
    return '$action failed';
  }

  @override
  String avSummaryDone(String action) {
    return '$action done';
  }

  @override
  String get dockNodeTitle => 'Node Runner';

  @override
  String ndReadFailed(String reason) {
    return 'Couldn\'t read package.json: $reason';
  }

  @override
  String get ndTabRun => 'Run';

  @override
  String get ndTabLog => 'Log';

  @override
  String ndPmChosen(String pm) {
    return '$pm (chosen)';
  }

  @override
  String ndPmLockfile(String pm, String file) {
    return '$pm — $file';
  }

  @override
  String ndPmField(String pm) {
    return '$pm — packageManager field';
  }

  @override
  String ndPmDefault(String pm) {
    return '$pm (default)';
  }

  @override
  String get ndActionRun => 'Run';

  @override
  String get ndActionBuild => 'Build';

  @override
  String get ndActionPackage => 'Package';

  @override
  String get ndActionTest => 'Test';

  @override
  String get ndActionLint => 'Check';

  @override
  String get ndActionInstall => 'Install';

  @override
  String get ndActionLabel => 'Action';

  @override
  String ndScriptsTitle(String count) {
    return 'Scripts ($count)';
  }

  @override
  String get ndScriptSearch => 'Search scripts';

  @override
  String get ndRoleGuessed => 'Role guessed from the command';

  @override
  String get ndHooks => 'incl. pre/post';

  @override
  String get ndRunScript => 'Run this script';

  @override
  String get ndOptionsTitle => 'Options';

  @override
  String get ndPmFieldLabel => 'Package manager';

  @override
  String get ndPmAuto => 'Auto';

  @override
  String get ndExtraArgs => 'Extra arguments';

  @override
  String get ndCommandsTitle => 'Command to run';

  @override
  String ndEnvRemoved(String names) {
    return 'Removed from the environment: $names';
  }

  @override
  String get ndStop => 'Stop';

  @override
  String get ndCancel => 'Cancel';

  @override
  String get ndInstallNeededBanner =>
      'Dependencies need to be installed (node_modules is missing or older than the lock file). Nothing is installed automatically.';

  @override
  String ndDroppedTarget(String name) {
    return 'The saved script “$name” isn\'t on this branch, so the default script was selected.';
  }

  @override
  String get ndBlockNoScript => 'There is no script to run.';

  @override
  String get ndBlockReadFailed =>
      'package.json couldn\'t be read, so nothing can run.';

  @override
  String get ndOpenOutputFolder => 'Open output folder';

  @override
  String ndOpenUrl(String url) {
    return 'Open $url';
  }

  @override
  String get ndHintToolMissing =>
      'npm, pnpm, yarn, bun or node wasn\'t found. Check that Node.js is installed, or set node in the tool paths.';

  @override
  String get ndHintElectronInstall =>
      'The Electron binary isn\'t installed. Delete node_modules/electron and install again.';

  @override
  String get ndHintMissingModules =>
      'node_modules is missing or incomplete. Install the dependencies and try again.';

  @override
  String get ndHintPortInUse =>
      'The port is already in use. Stop the other server or add an argument that changes the port.';

  @override
  String get ndHintOpenssl =>
      'This is an old webpack with a newer Node. Use an older Node, or run with NODE_OPTIONS=--openssl-legacy-provider.';

  @override
  String get ndHintEngine =>
      'The current Node version doesn\'t match engines.node in package.json. See the Doctor tab.';

  @override
  String get ndHintSymlink =>
      'Windows can\'t create symbolic links. Turn on Developer Mode or run with administrator rights.';

  @override
  String get ndHintPermission =>
      'No write permission. Check that it isn\'t trying a global install.';

  @override
  String ndHintMissingCommand(String name) {
    return 'Couldn\'t find “$name”. Check that Node.js is installed, or set it in the tool paths.';
  }

  @override
  String get ndChecksTitle => 'Environment check';

  @override
  String get ndChecksStale => 'The branch changed — check again.';

  @override
  String get ndRecheck => 'Check again';

  @override
  String ndCheckNodeOk(String version) {
    return 'Node $version';
  }

  @override
  String get ndCheckNodeFail => 'Couldn\'t find Node (node)';

  @override
  String ndCheckReqOk(String value, String source) {
    return 'Node meets the $source requirement ($value)';
  }

  @override
  String ndCheckReqWarn(String value, String source) {
    return 'Node doesn\'t meet the $source requirement ($value) — with nvm, fnm or volta only apps opened from a terminal use that version';
  }

  @override
  String ndCheckManagerOk(String pm, String version) {
    return '$pm $version';
  }

  @override
  String ndCheckManagerFail(String pm) {
    return 'Couldn\'t find $pm (pnpm and yarn can be enabled with corepack enable)';
  }

  @override
  String ndCheckFieldOk(String value) {
    return 'Matches the packageManager field ($value)';
  }

  @override
  String ndCheckFieldWarn(String value) {
    return 'Differs from the packageManager field ($value)';
  }

  @override
  String ndCheckLockfilesWarn(String files) {
    return 'More than one lock file: $files';
  }

  @override
  String get ndCheckModulesOk => 'node_modules is up to date';

  @override
  String get ndCheckModulesMissing =>
      'node_modules is missing — install the dependencies';

  @override
  String get ndCheckModulesStale =>
      'node_modules is older than the lock file — you may need to install';

  @override
  String get ndCheckElectronEnv =>
      'ELECTRON_RUN_AS_NODE is set — it is removed from the child environment when running';

  @override
  String get ndCheckElectronBinOk => 'The Electron binary is installed';

  @override
  String get ndCheckElectronBinWarn =>
      'The Electron binary is missing — delete node_modules/electron and install again';

  @override
  String ndCheckProjectFail(String reason) {
    return 'package.json: $reason';
  }

  @override
  String ndSummaryRunning(String name) {
    return 'running $name';
  }

  @override
  String ndSummaryFailed(String name) {
    return '$name failed';
  }

  @override
  String get ndSummaryInstallNeeded => 'install needed';

  @override
  String get settingsUiFont => 'Font';

  @override
  String settingsFontDefault(String name) {
    return '$name (default)';
  }

  @override
  String get settingsFontSearchHint => 'Type a font name to search';

  @override
  String get settingsEditorFont => 'Editor font';

  @override
  String get settingsEditorFontHelp =>
      'The font used in the editor. Only fixed-width fonts can be chosen so that columns line up.';

  @override
  String get settingsEditorScheme => 'Editor color scheme';

  @override
  String get settingsEditorSchemeHelp =>
      'Background, text and syntax colors of the editor. You can pick one that differs from the app theme.';

  @override
  String get settingsEditorSchemeFollow => 'Follow app theme';

  @override
  String get settingsTextScale => 'Screen text size';

  @override
  String get settingsTextScaleReset => 'Reset to 100%';

  @override
  String get explorerNewFile => 'New file';

  @override
  String get explorerNewFileTitle => 'Create a new file';

  @override
  String get explorerNewFileHint => 'File name (folder/name.ext also works)';

  @override
  String explorerNewFileBase(String dir) {
    return 'Created in: $dir';
  }

  @override
  String get explorerNewFileCreate => 'Create';

  @override
  String get explorerNewFileExists => 'That file already exists.';

  @override
  String get explorerNewFileInvalid =>
      'Invalid name. It points outside the project or contains characters that cannot be used.';

  @override
  String explorerNewFileFailed(String error) {
    return 'Could not create the file: $error';
  }

  @override
  String get bdStepPackage => 'Upload package';

  @override
  String get bdMethodTitle => 'Where packages are built';

  @override
  String get bdMethodLocal => 'This computer';

  @override
  String get bdMethodCi => 'GitHub CI';

  @override
  String get bdMethodLocalWhy =>
      'Creates a draft release, then builds and uploads the package on this computer. Upload from macOS and from Windows, then publish.';

  @override
  String bdMethodCiManual(String file) {
    return 'After pushing the tag the app runs $file. CI builds every OS and publishes the release.';
  }

  @override
  String bdMethodNoScript(String file) {
    return 'This folder has no $file, so packages cannot be built on this computer. Without CI the app only creates the GitHub release.';
  }

  @override
  String bdMethodTagRunsCi(String file) {
    return '$file also runs on tag push and creates a release. Remove its tags trigger to package locally.';
  }

  @override
  String get bdCiStart => 'Start CI';

  @override
  String get bdPackageWhy =>
      'Building and signing takes several minutes. On the other OS, open the release tab in Taskbench there and use \"Upload this computer\'s package\" — it adds to this tag without a new version.';

  @override
  String get bdReleaseOpenPage => 'Open release page';

  @override
  String get bdReleaseRunInstaller => 'Run installer';

  @override
  String get bdPackageRunning =>
      'Building and uploading — output is in the command log.';

  @override
  String get bdPackageBuild => 'Build and upload';

  @override
  String get bdPackageKeepDraft => 'Finish, keep as draft';

  @override
  String get bdPackageMenu => 'Build and upload package';

  @override
  String bdPackageConfirmTitle(String tag) {
    return 'Upload this computer\'s package to $tag?';
  }

  @override
  String get bdDonePackageUploaded => 'Package uploaded';

  @override
  String bdOsOptional(String os) {
    return '$os (optional)';
  }

  @override
  String bdPackageUploadedHere(String os, String missing) {
    return 'The $os package is uploaded. Still missing: $missing. Finish as draft, then upload from that computer.';
  }

  @override
  String get bdPackageAllUploaded =>
      'All required packages are uploaded. Publish the draft.';

  @override
  String get bdOsUploaded => 'Uploaded';

  @override
  String get bdOsNotUploaded => 'Not uploaded yet';

  @override
  String bdAddPackageTitle(String tag) {
    return '$tag — packages per OS';
  }

  @override
  String get bdAddPackageWhy =>
      'The version and tag already exist. Other OSes add only their package from this tag — no new version. Linux is optional.';

  @override
  String bdAddPackageThisOs(String os) {
    return 'Upload this computer\'s ($os) package';
  }

  @override
  String bdAddPackageAgain(String os) {
    return 'Upload $os package again';
  }

  @override
  String bdPackageConfirmInPlace(String tag) {
    return 'The checkout matches $tag, so the package is built here. An asset with the same name is replaced.';
  }

  @override
  String bdPackageConfirmWorktree(String tag) {
    return 'The checkout differs from $tag. $tag is checked out into a temporary folder, built there and removed — your branch and changes stay as they are. It builds from scratch, so it takes longer. An asset with the same name is replaced.';
  }

  @override
  String bdPackageTagMissing(String tag) {
    return 'Tag $tag was not found. Check that it is pushed.';
  }

  @override
  String get bdPublishIncompleteTitle => 'Some OSes are not uploaded yet';

  @override
  String bdPublishIncompleteMessage(String missing) {
    return 'No package for $missing. Publish anyway? You can still add packages after publishing.';
  }

  @override
  String get bdToolsTitle => 'Needed on this computer';

  @override
  String get bdToolsReady => 'This computer is ready to package';

  @override
  String get bdToolsChecking => 'Checking what packaging needs';

  @override
  String get bdToolFlutter =>
      'Flutter is not on PATH. Install it: docs.flutter.dev/get-started/install';

  @override
  String get bdToolGh => 'GitHub CLI (gh) is not installed.';

  @override
  String get bdToolGhAuth => 'gh is not logged in.';

  @override
  String get bdToolPython =>
      'No Python, so the README check is skipped. (optional)';

  @override
  String get bdToolXcode =>
      'Xcode is missing or not selected. Install it from the App Store, then run:';

  @override
  String get bdToolCocoapods => 'CocoaPods is not installed.';

  @override
  String get bdToolCreateDmg =>
      'create-dmg is not installed. It builds the DMG.';

  @override
  String get bdToolDeveloperId =>
      'No \"Developer ID Application\" certificate in the keychain. Create one in Xcode → Settings → Accounts → Manage Certificates, or import your .p12.';

  @override
  String get bdToolNotary =>
      'Notarization credentials are not stored (or no network). Fill in <...> and run it in a terminal; it asks for an app-specific password.';

  @override
  String get bdToolVisualStudio =>
      'Visual Studio with \"Desktop development with C++\" is not installed.';

  @override
  String get bdToolInnoSetup =>
      'Inno Setup 6 is not installed. It builds the installer.';

  @override
  String get bdToolLinux => 'Linux desktop build tools are missing.';

  @override
  String get bdMethodPublicRepo =>
      'This repository is public, so GitHub Actions is free. GitHub CI is the default.';

  @override
  String get bdMethodPublicNoWorkflow =>
      'This repository is public but has no release workflow, so packages are built here. Add a release.yml with a publish input to use CI.';

  @override
  String get bdMethodPrivateRepo =>
      'This repository is private, so Actions minutes are metered. This computer is the default.';

  @override
  String bdNoReleaseTitle(String tag) {
    return '$tag — no release yet';
  }

  @override
  String get bdNoReleaseLocal =>
      'The tag exists but has no GitHub release. Uploading a package creates a draft release. No new version is made.';

  @override
  String get bdNoReleaseCi =>
      'The tag exists but has no GitHub release. Running CI builds every OS and publishes it.';

  @override
  String get bdNoReleaseCiRunning =>
      'CI is running for this tag. The release is published when it finishes.';

  @override
  String bdCiReleaseConfirmTitle(String tag) {
    return 'Release $tag with CI?';
  }

  @override
  String bdCiReleaseConfirmMessage(String file) {
    return 'Runs $file. When every build succeeds the release is published right away.';
  }

  @override
  String bdDoneCiRelease(String tag) {
    return 'Started the CI release of $tag';
  }

  @override
  String get bdRetagMenu => 'Re-release at the same version';

  @override
  String bdRetagConfirmTitle(String tag) {
    return 'Move $tag to the current commit?';
  }

  @override
  String bdRetagMessage(String from, String to, String ref) {
    return 'This release was never published, so its tag can be moved.\n\n$from → $to ($ref)\n\nDeletes the remote and local tag, then tags the new commit again and pushes it. The draft release and its uploaded files are left as they are. Deleting the remote tag and pushing cannot be undone.';
  }

  @override
  String get bdRetagConfirm => 'Delete and retag';

  @override
  String bdDoneRetag(String tag) {
    return 'Moved $tag to the current commit';
  }

  @override
  String bdRetagPublished(String tag) {
    return '$tag is already published, so its tag can\'t be moved. Release the next version instead.';
  }

  @override
  String get bdRetagNoGithub =>
      'A GitHub repository and a gh login are needed to check that the release was never published.';

  @override
  String bdRetagUnknown(String tag) {
    return 'Couldn\'t check the state of the $tag release, so this is blocked. Check the network and gh login and try again.';
  }

  @override
  String bdRetagTagMissing(String tag) {
    return 'The $tag tag exists neither locally nor on the remote.';
  }

  @override
  String bdRetagTargetMissing(String ref) {
    return 'Couldn\'t find the commit to move to ($ref).';
  }

  @override
  String bdRetagAlreadyThere(String tag, String ref) {
    return '$tag is already on the current commit ($ref); nothing to move.';
  }

  @override
  String get bdRetagAssetsHeader => 'Files that stay on the draft:';

  @override
  String get bdRetagAssetsNone => 'No files are uploaded to the draft.';

  @override
  String get bdRetagAssetsUnknown =>
      'Couldn\'t read the files uploaded to the draft. Nothing is deleted, but you can\'t tell which OSes are there or which to upload again.';

  @override
  String bdRetagAssetsRedo(String os) {
    return 'Files that stay may have been built from the old commit. Package $os again from the new tag on each computer — files with the same name are overwritten.';
  }

  @override
  String get bdRetagChecksumNote =>
      'The checksum file\'s per-OS lines are refreshed when you upload again.';

  @override
  String bdDoneRetagRedo(String tag, String os) {
    return 'Moved $tag to the current commit. Upload again for: $os';
  }

  @override
  String bdPackageTagFetchFailed(String tag, String detail) {
    return 'Couldn\'t fetch tag $tag from the remote, so this stopped. Building from this computer\'s old tag could upload old code. Check the network and that the tag is on the remote.\n$detail';
  }

  @override
  String bdPackageTagUpdated(String tag, String from, String to) {
    return '$tag on this computer differed from the remote, so it was updated ($from → $to). This release was re-tagged.';
  }

  @override
  String get bdRetagAssetsStale =>
      'Files that stay may have been built from the old commit. Package again from the new tag on each computer — files with the same name are overwritten.';

  @override
  String editorUntitled(int n) {
    return 'Untitled $n';
  }

  @override
  String get explorerSaveAsTitle => 'Save new file';

  @override
  String get explorerSaveAsHint =>
      'File name to save as (folder/name.ext also works)';

  @override
  String get explorerMenuOpen => 'Open';

  @override
  String get explorerMenuNewFile => 'New file…';

  @override
  String get explorerMenuNewFolder => 'New folder…';

  @override
  String get explorerMenuRename => 'Rename';

  @override
  String get explorerMenuCopy => 'Copy';

  @override
  String get explorerMenuCut => 'Cut';

  @override
  String get explorerMenuPaste => 'Paste';

  @override
  String get explorerMenuDelete => 'Delete';

  @override
  String get explorerMenuCopyPath => 'Copy path';

  @override
  String get explorerMenuReveal => 'Show in file manager';

  @override
  String get explorerRenameTitle => 'Rename';

  @override
  String get explorerRenameConfirm => 'Rename';

  @override
  String get explorerNewFolderTitle => 'Create a new folder';

  @override
  String get explorerNewFolderHint => 'Folder name (parent/child also works)';

  @override
  String get explorerNameInvalid =>
      'Invalid name. It is empty or contains characters that cannot be used.';

  @override
  String get explorerNameExists => 'That name already exists.';

  @override
  String explorerDeleteTitle(String name) {
    return 'Delete $name';
  }

  @override
  String get explorerDeleteTrashBody => 'It will be moved to the trash.';

  @override
  String get explorerDeleteForeverBody =>
      'The trash is not available, so it will be deleted permanently. This cannot be undone.';

  @override
  String get explorerDeleteFolderNote =>
      'Everything inside the folder is deleted too.';

  @override
  String get explorerDeleteDirtyNote =>
      'An open file has unsaved changes. Its tab stays open, and saving recreates the file.';

  @override
  String get explorerDeleteConfirm => 'Delete';

  @override
  String get explorerConflictTitle => 'That name already exists';

  @override
  String explorerConflictBody(String dir, String name) {
    return '$name already exists in $dir. What do you want to do?';
  }

  @override
  String get explorerConflictReplace => 'Replace';

  @override
  String get explorerConflictKeepBoth => 'Keep both';

  @override
  String get explorerIntoSelf =>
      'A folder cannot be moved or copied into itself.';

  @override
  String get explorerSourceMissing => 'The source could not be found.';

  @override
  String explorerOpFailed(String error) {
    return 'The operation failed: $error';
  }

  @override
  String get ghAdminTitle => 'GitHub management';

  @override
  String get ghAdminStorage => 'Storage';

  @override
  String ghAdminUpdatedAt(String time) {
    return 'Updated $time';
  }

  @override
  String get ghAdminStop => 'Stop loading';

  @override
  String get ghAdminNeedLogin => 'Log in to GitHub first';

  @override
  String get ghAdminNeedGh => 'Install gh (GitHub CLI) first';

  @override
  String get ghAdminLogin => 'Log in';

  @override
  String get ghAdminEmpty => 'No repositories';

  @override
  String get ghAdminListFailed => 'Couldn\'t read the repository list.';

  @override
  String ghAdminRateLimited(String time) {
    return 'Stopped at the GitHub rate limit. Try again after $time.';
  }

  @override
  String ghAdminPartial(int n) {
    return 'Some values could not be read for $n repositories. Hover a dash to see why.';
  }

  @override
  String get ghAdminBilled => 'Billable';

  @override
  String get ghAdminFree => 'Not billed';

  @override
  String ghAdminProgress(int done, int total) {
    return 'Loading $done/$total';
  }

  @override
  String ghAdminExcluded(int n) {
    return 'Totals are missing values for $n repositories';
  }

  @override
  String get ghAdminFilterAll => 'All';

  @override
  String get ghAdminPrivate => 'Private';

  @override
  String get ghAdminPublic => 'Public';

  @override
  String get ghAdminArchived => 'Archived';

  @override
  String get ghAdminBilledOnly => 'Billable only';

  @override
  String get ghAdminSearch => 'Search repositories';

  @override
  String get ghAdminColRepo => 'Repository';

  @override
  String get ghAdminColVisibility => 'Visibility';

  @override
  String get ghAdminColPushed => 'Last push';

  @override
  String get ghAdminColArtifacts => 'Artifacts';

  @override
  String get ghAdminColAssets => 'Release assets';

  @override
  String get ghAdminColCache => 'Caches';

  @override
  String get ghAdminNoMatch => 'No repositories match';

  @override
  String get ghAdminFootnote =>
      '● Billable (artifacts in private repositories). Sizes are what is stored now, not a bill. Packages are not included.';

  @override
  String get ghAdminCacheOver =>
      'Over the included 10 GB. If the cache limit was raised, the excess is billed.';

  @override
  String ghAdminOpenOnGithub(String repo) {
    return '$repo — open on GitHub';
  }

  @override
  String ghAdminLine(String total) {
    return 'Storage $total';
  }

  @override
  String ghAdminLineBilled(String total, String billed) {
    return 'Storage $total · billable $billed';
  }

  @override
  String get ghAdminManage => 'Manage';

  @override
  String get ghAdminNotOwned =>
      'This repository isn\'t in your own list (organization repositories aren\'t supported yet)';

  @override
  String get ghAdminShowAll => 'Show all';

  @override
  String ghAdminPicked(int n) {
    return '$n selected';
  }

  @override
  String get ghAdminCleanArtifacts => 'Clean up artifacts';

  @override
  String get ghAdminCleanAssets => 'Clean up release assets';

  @override
  String get ghAdminMakeList => 'Show what will be deleted';

  @override
  String get ghAdminBack => 'Change options';

  @override
  String ghAdminDelete(int n, String size) {
    return 'Delete $n · $size';
  }

  @override
  String get ghAdminStopDelete => 'Stop';

  @override
  String ghAdminRepoCount(int n) {
    return '$n repositories';
  }

  @override
  String get ghAdminAllArtifacts => 'All';

  @override
  String get ghAdminOldArtifacts => 'Old ones only';

  @override
  String get ghAdminDays => 'Older than (days)';

  @override
  String get ghAdminKeepReleases => 'Latest releases to keep';

  @override
  String get ghAdminKeepLess => 'Fewer';

  @override
  String get ghAdminKeepMore => 'More';

  @override
  String get ghAdminKeepNote =>
      'GitHub\'s Latest release and drafts are always kept. Releases, tags and notes are not deleted.';

  @override
  String ghAdminPlanFailed(String repo, String error) {
    return '$repo: skipped, the list could not be built. $error';
  }

  @override
  String ghAdminSkippedRunning(int n) {
    return 'Left out $n artifacts from running workflows.';
  }

  @override
  String ghAdminSkippedArchived(String repos) {
    return 'Left out archived repositories, their assets can\'t be deleted: $repos';
  }

  @override
  String get ghAdminNothing => 'Nothing to delete';

  @override
  String get ghAdminIrreversible => 'This can\'t be undone.';

  @override
  String ghAdminBilledRemoved(String size) {
    return 'Billable storage goes down by $size.';
  }

  @override
  String get ghAdminAccrued =>
      'Charges already accrued this billing cycle remain.';

  @override
  String get ghAdminLinksBreak =>
      'Download links to old versions (README, package managers, update feeds) will break.';

  @override
  String ghAdminDeleted(int n, String size) {
    return 'Deleted $n · $size';
  }

  @override
  String ghAdminGone(int n) {
    return '$n were already gone';
  }

  @override
  String ghAdminRemaining(int n) {
    return '$n were left undeleted';
  }

  @override
  String ghAdminFailedCount(int n) {
    return '$n could not be deleted';
  }

  @override
  String get ghAdminAllowUnarchive =>
      'Unarchive temporarily, clean up, then archive again';

  @override
  String ghAdminWillUnarchive(String repos) {
    return 'Will unarchive and archive again: $repos';
  }

  @override
  String ghAdminRearchiveFailed(String repos) {
    return 'Couldn\'t archive again. These are currently unarchived: $repos';
  }

  @override
  String get ghAdminRepos => 'Repositories';

  @override
  String get ghAdminArchive => 'Archive';

  @override
  String get ghAdminUnarchive => 'Unarchive';

  @override
  String get ghAdminArchiveNote =>
      'Archiving makes a repository read-only, releases included. Clean up first if you need to.';

  @override
  String get ghAdminRearchiveTitle => 'Archive again';

  @override
  String get ghAdminRearchiveNote =>
      'These were unarchived for a cleanup and are still unarchived.';

  @override
  String get ghAdminLeave => 'Leave as is';

  @override
  String get ghAdminMakePublic => 'Make public';

  @override
  String ghAdminMakePublicTitle(String repo) {
    return 'Make $repo public';
  }

  @override
  String get ghAdminPublicCode =>
      'Anyone can see and fork the code and its whole history, including keys or passwords committed in the past';

  @override
  String get ghAdminPublicLogs => 'Actions history and logs become public';

  @override
  String get ghAdminPublicRules => 'Push rulesets are turned off';

  @override
  String get ghAdminPublicStars => 'Stars and watchers are erased';

  @override
  String get ghAdminPublicForks =>
      'Private forks are detached and stay private';

  @override
  String get ghAdminPublicNoRecall =>
      'Making it private again can\'t take back copies already made.';

  @override
  String ghAdminTypeName(String name) {
    return 'Type $name to confirm';
  }

  @override
  String ghAdminChecking(String repo) {
    return 'Checking $repo…';
  }

  @override
  String get ghAdminCheckingRuns => 'Checking running workflows';

  @override
  String get ghAdminReadingArtifacts => 'Reading artifacts';

  @override
  String get ghAdminReadingReleases => 'Reading releases';

  @override
  String ghAdminCheckProgress(int n, int total, int found) {
    return 'Repository $n of $total · $found items found';
  }

  @override
  String ghAdminDeleting(String repo, String name) {
    return 'Deleting $repo · $name…';
  }

  @override
  String get fdBetaTitle => 'Beta installer';

  @override
  String get fdBetaHelp =>
      'Builds an installer for this computer, or an Android APK, from the current code, without bumping the version, committing or tagging. It goes into the build/beta folder.';

  @override
  String fdBetaVersion(String version) {
    return 'Version $version';
  }

  @override
  String get fdBetaReading => 'Reading version and signing info…';

  @override
  String get fdBetaNoVersion => 'Can\'t read the version in pubspec.yaml.';

  @override
  String fdBetaSignedWith(String identity) {
    return 'Signed with $identity';
  }

  @override
  String get fdBetaUnsigned =>
      'No Developer ID certificate, so it isn\'t signed for distribution. On another Mac, the first launch needs \"Open Anyway\" in System Settings → Privacy & Security.';

  @override
  String get fdBetaNotarize =>
      'Notarize (takes a few minutes — opens directly on other Macs)';

  @override
  String get fdBetaZipNote =>
      'No installer/windows/app.iss, so the app is packed as a zip instead of an installer.';

  @override
  String get fdBetaNoInno =>
      'Inno Setup is missing. Install it or choose ISCC.exe in Settings → Tools.';

  @override
  String get fdBetaNoAppName =>
      'Can\'t read the app name (PRODUCT_NAME in macos/Runner/Configs/AppInfo.xcconfig, BINARY_NAME in windows/CMakeLists.txt).';

  @override
  String get fdBetaAction => 'Make beta installer';

  @override
  String get fdBetaRefresh => 'Read again';

  @override
  String get fdBetaDone => 'Done';

  @override
  String get fdBetaReveal => 'Show in folder';

  @override
  String get fdBetaFailed =>
      'Couldn\'t make it. Check the output in the Log tab.';

  @override
  String get fdBetaNotaryFailed =>
      'Notarization failed. The installer itself was made. If there\'s no notary profile, store one once in Terminal: xcrun notarytool store-credentials daylight-notary --apple-id <Apple ID> --team-id <Team ID>';

  @override
  String get fdBetaStepBuild => 'Release build';

  @override
  String get fdBetaStepSign => 'Sign with Developer ID';

  @override
  String get fdBetaStepCopy => 'Copy the app for the DMG';

  @override
  String get fdBetaStepImage => 'Make the DMG';

  @override
  String get fdBetaStepNotarize => 'Notarize';

  @override
  String get fdBetaStepStaple => 'Staple the ticket';

  @override
  String get fdBetaStepInstaller => 'Make the installer';

  @override
  String get fdBetaStepZip => 'Pack as zip';

  @override
  String get fdBetaTargetMac => 'macOS';

  @override
  String get fdBetaTargetWindows => 'Windows';

  @override
  String get fdBetaTargetAndroid => 'Android APK';

  @override
  String get fdBetaApkDebugSigned =>
      'No release signing is set up, so it\'s signed with the debug key. Testers can install it, but switching to a properly signed build later needs an uninstall first.';

  @override
  String get pcPageCheckup => '1 Check';

  @override
  String pcPageCheckupMissing(int count) {
    return '1 Check · $count to do';
  }

  @override
  String get pcCheckupRun => 'Check again';

  @override
  String pcCheckupMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count required steps left',
      one: '1 required step left',
    );
    return '$_temp0';
  }

  @override
  String get pcCheckupReady =>
      'Everything that can be checked from here is ready. Check the ⓘ items yourself.';

  @override
  String get pcNeedsRemoteHelp =>
      'Needs: 64-bit Windows 10 or 11, a graphics card with a hardware encoder, wired LAN, and a program that sends the screen';

  @override
  String get pcNeedsLocalHelp =>
      'Needs: an app that shows the remote screen, and a network that reaches the PC';

  @override
  String pcCkHostOk(String host) {
    return 'PC address: $host';
  }

  @override
  String get pcCkHostFail => 'No PC address yet';

  @override
  String get pcCkHostSteps =>
      'While the PC is on, use Find on home network in Set up to fill in its IP and MAC address. Do this once here even if the PC is already in your router\'s Wake-on-LAN list. Reserve the PC\'s IP in your router so it doesn\'t change.';

  @override
  String pcCkMacOk(String mac) {
    return 'MAC address for waking: $mac';
  }

  @override
  String get pcCkMacFail =>
      'Without a MAC address, the PC can\'t be turned on from here';

  @override
  String get pcCkMacSteps =>
      'Enter the MAC address of the PC\'s wired LAN in the settings. Many PCs don\'t wake over Wi-Fi.';

  @override
  String get pcCkOnOk => 'The PC is on and reachable from this computer';

  @override
  String get pcCkOnInfo =>
      'The PC isn\'t answering, so its side couldn\'t be fully checked';

  @override
  String get pcCkOnSteps =>
      'Turn on the PC and check again. If it\'s on but still doesn\'t answer, set the Windows network type to Private.';

  @override
  String get pcCkStreamOk => 'Vibepollo is running';

  @override
  String get pcCkStreamFail => 'Vibepollo isn\'t installed or isn\'t running';

  @override
  String get pcCkStreamOptional =>
      'Vibepollo (optional): only needed for the PC screen tab';

  @override
  String get pcCkStreamUnknown =>
      'Vibepollo: can be checked while the PC is on';

  @override
  String get pcCkStreamSteps =>
      '1. On the PC, open the download page, then get and run VibepolloSetup-….exe.\n2. In the PC\'s browser, open https://localhost:47990 and create an admin name and password. The certificate warning appears because the PC made its own certificate.\n\nDon\'t open port 47990 to the internet in your router.';

  @override
  String get pcCkParsecHost =>
      'Parsec on the PC: can\'t be seen from here, so check it yourself';

  @override
  String get pcCkParsecHostSteps =>
      '1. Install Parsec on the PC and sign in with the same account as on this computer.\n2. Make sure Hosting is on in Parsec\'s settings.\n3. The monitor must be connected directly to the graphics card. Try once whether connecting still works after the monitor turns itself off.';

  @override
  String get pcCkWake => 'Wake-on-LAN settings: check them on the PC';

  @override
  String get pcCkWakeSteps =>
      'Paste the check command into PowerShell on the PC. It only reads settings and changes nothing. Fix the lines marked [ !! ].\n\n• BIOS/UEFI: turn on Wake on LAN. The command can\'t check this one.\n• Wake on Magic Packet: Device Manager → Network adapters → Properties → Advanced.\n• Allow this device to wake the computer: the Power Management tab of the same window.\n• Fast Startup: if the PC doesn\'t wake after a full shutdown, turn off fast startup in Control Panel → Power Options → Choose what the power buttons do.';

  @override
  String get pcCkCopyScript => 'Copy PC check command';

  @override
  String get pcCkCopied => 'Copied. Paste it into PowerShell on the PC.';

  @override
  String pcCkAppOk(String app) {
    return '$app is installed';
  }

  @override
  String pcCkAppFail(String app) {
    return '$app isn\'t installed';
  }

  @override
  String pcCkAppOptional(String app) {
    return '$app (optional): not the app you chose to connect with';
  }

  @override
  String get pcCkAppSteps =>
      'Run the command below in a terminal, or install it from the download page, then check again.';

  @override
  String get pcCkDownload => 'Download page';

  @override
  String get pcCkOpenApp => 'Change the app';

  @override
  String get pcCkNetOk => 'On the PC\'s network, or able to reach the PC';

  @override
  String get pcCkNetWarn => 'On a different network from the PC';

  @override
  String get pcCkNetInfo => 'Can\'t tell whether this is the PC\'s network';

  @override
  String get pcCkNetSteps =>
      'Away from home, turn on the VPN to use Moonlight and the PC screen tab. See the VPN item above for setup steps.\nEven with the VPN on, the wake signal from here doesn\'t reach the PC. Turn it on from the Router (away) page.\nParsec connects from outside without a VPN.';

  @override
  String get pcCkPermOk => 'Local network access is allowed';

  @override
  String get pcCkPermFail =>
      'Local network access looks blocked (the router doesn\'t answer either)';

  @override
  String get pcCkOpenPermission => 'Open Local Network settings';

  @override
  String get pcCkPermInfo => 'Local network permission: not confirmed yet';

  @override
  String get pcCkPermSteps =>
      'Without it, the PC shows as not answering even when it\'s on, and waking doesn\'t work. Turn on Daylight Taskbench in System Settings → Privacy & Security → Local Network, then check again. If it\'s already on, turn it off and on and reopen the app.';

  @override
  String get pcRegisterNote =>
      'This is separate from the Wake-on-LAN list in your router. This app can\'t read that list, so it keeps its own copy of the addresses it needs to wake and check the PC.';

  @override
  String get pcFind => 'Find on home network';

  @override
  String get pcFinding => 'Searching';

  @override
  String get pcFindPick =>
      'Choose your PC to fill in its IP and MAC address. Other devices with file sharing can also appear, so check the name.';

  @override
  String get pcFindNone =>
      'No PC found. Turn on the PC, connect this computer to the same router, and search again. If it still isn\'t found, check the Local Network permission in System Settings, or copy the MAC address from your router\'s Wake-on-LAN list.';

  @override
  String get pcNotPaired =>
      'Not paired with the PC yet. Select Start pairing in the Check step.';

  @override
  String get pcCkPairOk => 'Moonlight is paired with the PC';

  @override
  String get pcCkPairFail => 'Moonlight isn\'t paired with the PC';

  @override
  String get pcCkPairInfo =>
      'Moonlight pairing: can\'t be seen from here, so check it yourself';

  @override
  String get pcCkPairSteps =>
      'Moonlight shows a number (PIN). Enter the same number in Vibepollo, and the PC lets this computer connect. You only do this once.\n\n1. Open Moonlight: select the PC to show a 4-digit PIN. Keep that window open.\n2. Open PIN page: sign in, enter that PIN and a name for this computer, then send.\n3. When the PIN window in Moonlight closes, you\'re done. Select Check again.\n\nIf you don\'t see the PIN field, go to Devices → Pair a device.';

  @override
  String get pcCkPairOpenApp => 'Open Moonlight';

  @override
  String get pcCkPairOpenPin => 'Open PIN page';

  @override
  String get pcCkPairStart =>
      'Pairing puts the same number (PIN) on both sides so the PC lets this computer connect. You only do this once.\n\nStart pairing passes the number to Moonlight and fills it in on the Vibepollo page. All you do is sign in and send it. The PC must be on with Vibepollo running.';

  @override
  String get pcCkPairStartButton => 'Start pairing';

  @override
  String get pcPairingNow =>
      'Sign in to Vibepollo below and this number is filled in. Check it, then send. If it isn\'t filled in, type it yourself. Keep Moonlight open.';

  @override
  String get pcPaired =>
      'Paired. Close the finished window in Moonlight, then connect from the Connect step.';

  @override
  String get pcPairFailed =>
      'Pairing didn\'t finish. Moonlight was closed or the number wasn\'t sent. Select Start pairing again.';

  @override
  String get pcMoonlightOpen =>
      'Moonlight is open. Quit it completely, then select Start pairing again.';

  @override
  String pcSaveFailed(String reason) {
    return 'Couldn\'t save the settings. Your changes will be lost when you close the app: $reason';
  }

  @override
  String get pcAlreadyOpen =>
      'Moonlight is already open, so a second one wasn\'t started. Open Desktop in that window, or quit Moonlight and try again to connect directly.';

  @override
  String get pcCkPairStartManual =>
      'Pairing puts the same number (PIN) on both sides so the PC lets this computer connect. You only do this once.\n\nStart pairing creates a number, passes it to Moonlight, and shows it here. Sign in to Vibepollo in your browser, enter that number, and send it. The PC must be on with Vibepollo running.';

  @override
  String get pcPairingManual =>
      'Open the PIN page, sign in, then enter this number and a name for this computer and send. Keep Moonlight open.';

  @override
  String get pcCkOutOk =>
      'Away from home: the PC is reachable from another network';

  @override
  String get pcCkOutInfo =>
      'Away from home (optional): turn on the VPN and check from another network, such as a phone hotspot';

  @override
  String pcCkOutSteps(String host) {
    return 'Connect through a VPN (WireGuard) on your home router. No port forwarding is needed, and the PC address stays the same as at home.\n\n1. On the router, register a DDNS name and reserve the PC\'s IP ($host).\n2. Turn on the router\'s WireGuard server, add this computer as a peer, and download its configuration file. On ipTIME it is under the VPN menu; set the internal VPN traffic option to NAT on.\n3. Install WireGuard on this computer, import the file, and edit it:\n   AllowedIPs = $host/32, router\'s VPN address/32\n   Endpoint = DDNS name:port (keep the port)\n   Remove the DNS line.\n4. Turn on the VPN and connect from another network.\n\nThe file holds a key to your home network, so don\'t send it to anyone. The wake signal doesn\'t travel over the VPN, so away from home, turn the PC on from the router page. Enter http://router\'s VPN address under \'Router address (away)\' in the remote PC settings and check that it opens.';
  }

  @override
  String get pcCkWakeOk =>
      'Wake (WOL): all Windows settings are on. Check Wake on LAN in the BIOS yourself';

  @override
  String pcCkWakeProblems(String items) {
    return 'Wake (WOL): some settings need fixing ($items)';
  }

  @override
  String get pcCkWakeDevice => 'device not allowed to wake the computer';

  @override
  String get pcCkWakeWireless => 'connected by Wi-Fi';

  @override
  String get pcCkWakeFast => 'Fast Startup is on';

  @override
  String get pcCkWakeSelfSteps =>
      'Fix only what is listed above, then check again.\n\n• Wake on Magic Packet: turn it on in Device Manager → Network adapters → Properties → Advanced.\n• Waking the computer: in the same window under Power Management, turn on \'Allow this device to wake the computer\'.\n• Wi-Fi: connect by wired LAN. Many PCs can\'t be woken over Wi-Fi.\n• Fast Startup: a PC that was shut down may not wake. Turn it off in Control Panel → Power Options → Choose what the power buttons do.\n\nWake on LAN in the BIOS/UEFI can\'t be read here, so check it yourself.';

  @override
  String get pcStepConnect => '2 Connect';

  @override
  String get pcToConnect => 'Continue to Connect';

  @override
  String get pcRolePick => 'Choose this computer\'s role';

  @override
  String get pcRoleHost => 'Remote PC';

  @override
  String get pcRoleHostHelp =>
      'The Windows PC you connect to. Checks that it can send its screen, then shows the address you need to connect.';

  @override
  String get pcRoleClient => 'Connecting PC';

  @override
  String get pcRoleClientHelp =>
      'Turns on the remote PC and connects to its screen. Checks the app and network you need.';

  @override
  String get pcRoleChange => 'Change role';

  @override
  String get pcHostNotHere =>
      'Only a Windows PC can be the remote PC. This computer\'s settings can\'t be read, so the PC you added is checked over the network. Open Taskbench on that PC for a fuller check.';

  @override
  String get pcCkHostSelf => 'The PC you added is this computer';

  @override
  String get pcCkHostSelfSteps =>
      'Add the other PC you want to connect to. If this computer is the one you connect to, select Change role and choose Remote PC.';

  @override
  String get pcCkHostNoIp => 'Couldn\'t read this PC\'s IP address';

  @override
  String get pcCkHostNoIpSteps =>
      'Make sure the LAN is connected, then check again.';

  @override
  String get pcCkOnClient =>
      'The PC isn\'t answering. If it\'s off, turn it on in the Connect step';

  @override
  String get pcCkReachOk => 'Vibepollo on the PC answers';

  @override
  String get pcCkReachFail => 'Vibepollo on the PC isn\'t answering';

  @override
  String get pcCkReachSteps =>
      'Vibepollo must be installed and running on the PC. Open Remote connection in Taskbench on that PC and choose the Remote PC role to see how to install it.';

  @override
  String get pcHostWait => 'What you need to accept a connection';

  @override
  String get pcHostAddress =>
      '1. On the connecting computer, open Remote connection in Taskbench, choose Connecting PC, and add this address.';

  @override
  String get pcHostPin =>
      '2. Select Start pairing on the connecting computer to get a four-digit PIN. Sign in to the PIN page and send that number. Skip this if you already sent it from the connecting computer. You only do this once.';

  @override
  String get pcHostParsec =>
      '2. Sign in to Parsec with the same account on the remote PC and the connecting computer.';

  @override
  String get pcHostReady =>
      '3. Connect from the Connect step on the connecting computer. If the remote PC is off, you can turn it on there.';

  @override
  String get pcConnectHelp =>
      'If the PC is off, turn it on. If it\'s on, connect.\nAway from home, turn on the VPN to connect, and turn on the PC from the router page. Add the router address in Remote PC settings to open that page here.';

  @override
  String get pcCkChange => 'Change';

  @override
  String pcCkHostOther(String host) {
    return 'PC address: $host (not the PC paired in Moonlight)';
  }

  @override
  String get pcCkHostOtherSteps =>
      'The address may be wrong. If you already connect to your PC with Moonlight, choose it below. If this is a new PC, keep the address and pair with it.';

  @override
  String pcCkUseKnown(String pc) {
    return 'Use this PC: $pc';
  }

  @override
  String get pcFindStreams => 'Remote screen program is running';

  @override
  String get pcCkVpnOk =>
      'The PC answers through the VPN (same address at home and away)';

  @override
  String get pcCkVpnNoAnswer =>
      'VPN: it\'s on, but the PC\'s remote screen doesn\'t answer through it';

  @override
  String get pcCkVpnOff =>
      'VPN: the PC isn\'t reached through a VPN. Keep it on to use the same address away from home';

  @override
  String get pcFindNoMac =>
      'Couldn\'t read the MAC address (enter it yourself)';

  @override
  String get pcMoonlightSettings => 'Moonlight settings';

  @override
  String get pcMoonlightSettingsHelp =>
      'Opens Moonlight without connecting, so you can change the resolution, frame rate, bitrate and more.';

  @override
  String get pcMoonlightSettingsOpen =>
      'Moonlight is open. Change the resolution and other settings from the gear at the top right, then select your PC and Desktop in that window to connect with them.';

  @override
  String get pcTitle => 'Remote connection';

  @override
  String get pcSettingsTitle => 'Remote PC settings';

  @override
  String get pcEmpty => 'Add your Windows PC';

  @override
  String get pcEmptyHelp => 'Turn it on and connect to its screen from here.';

  @override
  String get pcSetUp => 'Add PC';

  @override
  String get pcHost => 'PC address or name';

  @override
  String get pcHostInvalid =>
      'Enter only an IP address or name (e.g. 192.168.0.10)';

  @override
  String get pcMac => 'MAC address (needed to turn it on)';

  @override
  String get pcMacInvalid => 'A MAC address has 12 hex digits';

  @override
  String get pcRouterLan => 'Router address (at home)';

  @override
  String get pcRouterWan => 'Router address (away)';

  @override
  String get pcAddressInvalid => 'Not a web address';

  @override
  String get pcApp => 'Connect with';

  @override
  String get pcPasswordNote =>
      'Passwords aren\'t stored. Sign in on the router page itself.';

  @override
  String get pcOn => 'On';

  @override
  String get pcWaking => 'Turning on';

  @override
  String get pcChecking => 'Checking';

  @override
  String get pcNoAnswer => 'No answer';

  @override
  String get pcNoAnswerHelp =>
      'It\'s off, not reachable from this network, or blocked by a firewall.';

  @override
  String get pcUnknown => 'Unknown';

  @override
  String get pcCheck => 'Check again';

  @override
  String get pcWake => 'Turn on';

  @override
  String get pcWakeHelp =>
      'Sends a Wake-on-LAN signal. You must be on the same network as the PC.';

  @override
  String get pcWakeNeedsMac => 'Enter the MAC address in settings first';

  @override
  String get pcStopWaiting => 'Stop waiting';

  @override
  String pcConnectWith(String app) {
    return 'Connect with $app';
  }

  @override
  String get pcConnectWhenOn => 'Connect once it\'s on';

  @override
  String get pcWakeSent => 'Sent the wake signal.';

  @override
  String pcWakeFailed(String reason) {
    return 'Couldn\'t send the wake signal: $reason. Also check the Local Network permission in system settings.';
  }

  @override
  String get pcWakeTimeout =>
      'Still no answer. If you\'re away from home, turn it on from the router page below.';

  @override
  String pcAppMissing(String app) {
    return 'Couldn\'t open $app. See the Check step for how to install it.';
  }

  @override
  String get pcPageRouterLan => 'Router (home)';

  @override
  String get pcPageRouterWan => 'Router (away)';

  @override
  String get pcPageScreen => 'PC screen (Vibepollo)';

  @override
  String get pcPlainHttp => 'Not encrypted';

  @override
  String get pcPlainHttpWarning =>
      'This outside address isn\'t encrypted, so your password could be exposed on the way. Use a VPN or https if you can.';

  @override
  String get pcOpenInBrowser => 'Open in browser';

  @override
  String get pcPageFailed => 'Couldn\'t open the page';

  @override
  String get pcBack => 'Back';

  @override
  String get pcReload => 'Reload';

  @override
  String get pcConfirm => 'OK';

  @override
  String pcLoginTo(String host) {
    return 'Sign in to $host';
  }

  @override
  String get pcUser => 'User name';

  @override
  String get pcPassword => 'Password';

  @override
  String pcCertificateNew(String address) {
    return 'The certificate of $address can\'t be verified. Routers and Vibepollo usually sign their own. If this is your device, the certificate will be remembered.';
  }

  @override
  String pcCertificateChanged(String address) {
    return 'The certificate of $address differs from the one you trusted. Unless you reset or reinstalled the device, cancel: this may be a different device.';
  }

  @override
  String get pcCertificateTrust => 'It\'s my device';

  @override
  String get fdBetaSign => 'Sign with Developer ID';

  @override
  String get fdBetaSignSkipped =>
      'Signing and notarizing are skipped. On other Macs the first launch needs \"Open Anyway\" in System Settings → Privacy & Security.';

  @override
  String get fdBetaNotNotarized =>
      'Not notarized. On other Macs the first launch needs \"Open Anyway\" in System Settings → Privacy & Security.';

  @override
  String get fdBetaNotarizeOnly => 'Notarize only';

  @override
  String get fdBetaSkipNotarize => 'Skip notarizing';

  @override
  String get fdBetaZipInstead =>
      'Zip instead of an installer (no Inno Setup needed)';

  @override
  String get fdBetaUseZip => 'Make a zip';

  @override
  String get fdBetaOpenPubspec => 'Open pubspec.yaml';

  @override
  String get fdBetaUseFallbackVersion => 'Use 0.0.0-beta';

  @override
  String get fdBetaUnsupportedMac =>
      'This project has no macos/ or android/ folder, so there is no beta installer this Mac can make. For iPhone, choose the device above and install directly.';

  @override
  String get fdBetaUnsupportedWindows =>
      'This project has no windows/ or android/ folder, so there is no beta installer this PC can make.';

  @override
  String get fdBusyBuild => 'Another build, run or clean is in progress.';

  @override
  String get fdBusyBeta => 'A beta installer is being made.';

  @override
  String get fdBusyCleaning => 'The project is being cleaned.';

  @override
  String fdStepsPlatformMissing(String platform) {
    return '1. Run in the project folder: flutter create --platforms=$platform .\n2. Review and commit the new folder\n3. Or choose another device this project supports';
  }

  @override
  String get bdReleaseGhWhy =>
      'Releasing through a pull request needs gh. Starting now commits straight to the default branch without one.';

  @override
  String get bdReleaseGhLogin => 'Sign in to GitHub';

  @override
  String get bdReleaseStartDirect => 'Start without a PR';

  @override
  String get bdCheckGitBashWhy =>
      'Used to run the version and packaging scripts. Install it, then check again.';

  @override
  String get bdCheckGitBashGet => 'Get Git for Windows';

  @override
  String bdCheckNoChanges(String branch) {
    return 'The remote $branch has no new commits, and no unmerged branch was found.';
  }

  @override
  String bdCheckWaiting(String name, int count, String base) {
    return '$count commits on $name are not in $base yet. Releases are made from $base, so merge them first, then check again.';
  }

  @override
  String bdCheckWaitingPr(String name, int count, String base, int number) {
    return '$count commits on $name are not in $base yet. Merge PR #$number, then check again.';
  }

  @override
  String get bdMergeShowPrTab => 'Show in the PR tab';

  @override
  String get bdTagTakenRemote =>
      'This tag is already on the remote. Do not reuse a published tag; make the next version.';

  @override
  String get bdTagTakenLocal =>
      'This tag already exists on this computer, perhaps from an earlier attempt.';

  @override
  String get bdTagNextVersion => 'Use the next version';

  @override
  String get bdTagDeleteLocal => 'Delete the local tag';

  @override
  String bdTagDeleteLocalTitle(String tag) {
    return 'Delete tag $tag?';
  }

  @override
  String get bdTagDeleteLocalMessage =>
      'Only the tag on this computer is deleted. Commits and the remote stay as they are.';

  @override
  String bdTagDeleteLocalDone(String tag) {
    return 'Deleted tag $tag';
  }

  @override
  String bdCiNotStarted(String file) {
    return 'The workflow has not started after 2 minutes. Actions may be turned off, the tagged commit may not contain $file, or GitHub may be slow.';
  }

  @override
  String get bdCiOpenActions => 'Open Actions';

  @override
  String get bdCiOpenSecrets => 'Open secrets settings';

  @override
  String get bdCiFailNotary =>
      'This looks like a notarization failure. Check the APPLE_ID, APPLE_ID_PASSWORD (app-specific password) and APPLE_TEAM_ID secrets, then re-run.';

  @override
  String get bdCiFailSigning =>
      'The macOS signing certificate could not be used. Check the MACOS_CERTIFICATE_P12_BASE64 and MACOS_CERTIFICATE_PASSWORD secrets, then re-run.';

  @override
  String get bdCiFailUntranslated =>
      'Some messages are not translated. Add the translations, commit, and release again as a new version. Re-running gives the same result.';

  @override
  String fdBetaNumberLast(int number, int count) {
    return 'Last was beta.$number, $count commits ago';
  }

  @override
  String fdBetaNumberSame(int number) {
    return 'Same commit as last time, so the number stays (beta.$number)';
  }

  @override
  String fdBetaNumberLastOnly(int number) {
    return 'Last was beta.$number';
  }

  @override
  String get fdBetaNumberEdit => 'Change the beta number';

  @override
  String get fdBetaNumberHelp =>
      'Use this to match betas made on another computer. The next beta continues from this number.';

  @override
  String get fdBetaNumberInvalid => 'Enter a number of 1 or more.';

  @override
  String get fdBetaDirty =>
      'Uncommitted changes are included. The version ends with .dirty.';

  @override
  String get fdBetaPresetQuick => 'Quick';

  @override
  String get fdBetaPresetShare => 'To share';

  @override
  String get fdBetaReuse =>
      'Reuse the last build (same commit and options, so building is skipped)';

  @override
  String fdBuildOptionsUsed(String options) {
    return 'Build options: $options';
  }

  @override
  String get makeTitle => 'Make';

  @override
  String get makeStepWhat => 'What';

  @override
  String get makeStepTarget => 'Target';

  @override
  String get makeStepCheck => 'Review';

  @override
  String get makeStepRun => 'Run';

  @override
  String get makeStepMake => 'Make';

  @override
  String get makeProject => 'Project';

  @override
  String get makeBranch => 'Branch';

  @override
  String makeBranchCurrent(String branch) {
    return '$branch (current)';
  }

  @override
  String makeBranchDetached(String sha) {
    return 'No branch ($sha)';
  }

  @override
  String makeLastCommit(String subject, String when) {
    return 'Last commit: $subject · $when';
  }

  @override
  String makeChanges(int count) {
    return '$count uncommitted changes';
  }

  @override
  String makeWillSwitch(String branch) {
    return 'Next switches to $branch.';
  }

  @override
  String makeCarryChanges(int count) {
    return 'Your $count uncommitted changes come along. If they get in the way, you are asked whether to stash them.';
  }

  @override
  String get makeKind => 'Kind';

  @override
  String get makeLocal => 'Local';

  @override
  String get makeLocalHelp =>
      'Runs on this computer or a connected device. Nothing is uploaded.';

  @override
  String get makeBeta => 'Beta';

  @override
  String get makeBetaHelp =>
      'Makes a file to hand to testers. No version bump, tag or upload.';

  @override
  String get makeRelease => 'Release';

  @override
  String makeReleaseHelp(String branch) {
    return 'Bumps the version, tags it and publishes, also as a pre-release. Made only from $branch.';
  }

  @override
  String get makeBetaFlutterOnly =>
      'Betas are only available for Flutter projects so far.';

  @override
  String get makeNoProject => 'No project to build was found in this folder.';

  @override
  String makeBusy(String dock) {
    return '$dock is working, so the branch and kind cannot change.';
  }

  @override
  String get makeShowProgress => 'Show progress';

  @override
  String get makeNextTarget => 'Next: target';

  @override
  String get makeNextCheck => 'Next: review';

  @override
  String get makeBack => 'Start over';

  @override
  String get makeThenBeta => 'Make a beta next';

  @override
  String get makeThenRelease => 'Release next';

  @override
  String get bdBumpNext => 'Next number';

  @override
  String get bdChannelStable => 'Final';

  @override
  String get bdChannelBeta => 'Beta';

  @override
  String get bdChannelPreWhy =>
      'Published on GitHub as a pre-release. It is not shown as the latest release, and can be made final later.';

  @override
  String get bdChannelPromoteOnly =>
      'There are no new commits since the last pre-release, so it can only be made final.';

  @override
  String bdCheckPromote(String tag) {
    return 'No new commits, but $tag can be made final.';
  }

  @override
  String bdVersionLower(String version) {
    return 'This is lower than the current version $version.';
  }

  @override
  String bdTagConfirmPreMessage(String tag, String branch) {
    return 'Tags the merge commit on $branch with $tag. Pushing publishes a pre-release, and published tags are not moved or deleted.';
  }

  @override
  String get bdPublishedAsStable =>
      'This pre-release version was published as a final release, so everyone sees it as the latest.';

  @override
  String get makeStepPrepare => 'Check · version · tag';

  @override
  String get makeNextRelease => 'Next: checks';

  @override
  String makeReleaseOn(String base) {
    return 'Releases are made from $base. Next switches to $base.';
  }

  @override
  String makeReleaseGap(String branch, int count, String base) {
    return '$count commits on $branch are not in $base yet. Next releases only what is in $base now.';
  }

  @override
  String makeReleaseGapNone(String branch, String base) {
    return 'All commits on $branch are in $base.';
  }

  @override
  String makeReleaseGapPr(String branch, String base) {
    return 'Create PR $branch → $base';
  }

  @override
  String get makeReleaseGapMerge => 'Merge this PR first.';

  @override
  String makeReleaseGapNoGh(String base) {
    return 'Merge into $base first. This is not a GitHub repository or gh is not ready, so a PR cannot be created here.';
  }

  @override
  String makeReleaseUnpushed(int count) {
    return '$count commits on this branch are not pushed, so they are not in the PR.';
  }

  @override
  String get makeReleaseAsBeta => 'Make a beta instead';

  @override
  String makeReleaseDirty(int count, String base) {
    return 'There are $count uncommitted changes, so this does not switch to $base. Commit or stash them first.';
  }

  @override
  String makeReleaseResume(String tag) {
    return 'Release $tag is in progress.';
  }

  @override
  String get makeReleaseResumeAction => 'Continue';

  @override
  String get makeHistoryTried => 'Run checked';

  @override
  String get makeHistoryBeta => 'Beta';

  @override
  String get makeHistoryRelease => 'Release';

  @override
  String get makeHistoryNotYet => 'Not yet';

  @override
  String makeHistoryBehind(int count, String label) {
    return '$count commits ago ($label)';
  }

  @override
  String makeHistoryElsewhere(String label) {
    return 'Another commit ($label)';
  }

  @override
  String makeHistoryDirty(String label) {
    return 'With uncommitted changes ($label)';
  }

  @override
  String makeHistoryReleased(String tag) {
    return 'Included in $tag';
  }

  @override
  String makeHistorySinceTag(String tag, int count) {
    return '$count commits since $tag';
  }

  @override
  String get makeHistoryNoTag => 'None yet';

  @override
  String get makeConfirm => 'It works';

  @override
  String get makeConfirmAsk => 'If the app works, mark this commit as checked.';

  @override
  String get makeConfirmAskDirty =>
      'If the app works, mark it as checked. It is recorded as run with uncommitted changes.';

  @override
  String get makeConfirmed => 'Marked as checked.';

  @override
  String get makeNextPill => 'Next';

  @override
  String get bdWinBuildTitle => 'Windows build (GitHub)';

  @override
  String get bdWinBuildWhy =>
      'Makes the installer without a Windows PC. Only commits pushed to GitHub are built.';

  @override
  String bdWinBuildTag(String tag) {
    return 'Tag $tag';
  }

  @override
  String bdWinBuildAhead(int count) {
    return '$count unpushed commit(s) won\'t be included.';
  }

  @override
  String get bdWinBuildStart => 'Build for Windows';

  @override
  String get bdWinBuildAgain => 'Build again';

  @override
  String bdWinBuildConfirmTitle(String ref) {
    return 'Build $ref for Windows?';
  }

  @override
  String get bdWinBuildConfirmMessage =>
      'This uses your GitHub Actions minutes because the repository is private. It usually takes a few minutes and doesn\'t change any tag or release.';

  @override
  String bdWinBuildStarted(String ref) {
    return 'Started the Windows build of $ref';
  }

  @override
  String get bdWinBuildWaiting => 'Waiting for GitHub to start the build…';

  @override
  String get bdWinBuildDownload => 'Download installer';

  @override
  String get bdWinBuildDownloaded => 'Downloaded the Windows installer';

  @override
  String get bdWinBuildUpload => 'Add to release';

  @override
  String bdWinBuildUploadTitle(String tag) {
    return 'Add the Windows installer to release $tag?';
  }

  @override
  String get bdWinBuildUploadMessage =>
      'Checks that the build\'s commit matches the tag, then uploads the installer and SHA256SUMS.txt.';

  @override
  String bdWinBuildNoRelease(String tag) {
    return 'There\'s no $tag release yet. Upload the macOS package first, then add this one here.';
  }

  @override
  String bdWinBuildOtherCommit(String tag) {
    return 'This build\'s commit differs from the current $tag tag. Build again.';
  }

  @override
  String get bdWinBuildNoInstaller =>
      'Couldn\'t find this version\'s Windows installer in the build output.';
}
