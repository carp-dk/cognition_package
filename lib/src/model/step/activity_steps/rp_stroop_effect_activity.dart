part of '../../../../model.dart';

/// Stroop Effect Test.
@JsonSerializable(includeIfNull: false, explicitToJson: true)
class RPStroopEffectActivity extends RPActivityStep {
  /// Contructor for creating a Stroop effect Test.
  RPStroopEffectActivity({
    required super.identifier,
    super.includeInstructions,
    super.includeResults,
    this.lengthOfTest = 40,
    this.displayTime = 1000,
    this.delayTime = 750,
    this.waitForAnswer = false,
  });

  /// Test duration in seconds. Default is 40 seconds.
  int lengthOfTest;

  /// Amount of time each word is displayed in milliseconds.
  /// Default is 1000 ms.
  int displayTime;

  /// Amount of time between words in ms. Default is 750 ms.
  int delayTime;

  /// Whether to wait for the user to answer each word before showing the
  /// next one.
  ///
  /// A word is always displayed for [displayTime] ms. If it has not been
  /// answered by then, it disappears and:
  ///  * if `true`, the test waits for the answer, and shows the next word
  ///    [delayTime] ms after it.
  ///  * if `false` (default), the word counts as a mistake and the next word
  ///    follows after [delayTime] ms.
  bool waitForAnswer;

  @override
  Widget stepBody(
    dynamic Function(dynamic) onResultChange,
    RPActivityEventLogger eventLogger,
  ) => RPUIStroopEffectActivityBody(this, eventLogger, onResultChange);

  @override
  Function get fromJsonFunction => _$RPStroopEffectActivityFromJson;
  factory RPStroopEffectActivity.fromJson(Map<String, dynamic> json) =>
      FromJsonFactory().fromJson<RPStroopEffectActivity>(json);
  @override
  Map<String, dynamic> toJson() => _$RPStroopEffectActivityToJson(this);
}
