# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.8.6] - 2026-11-28

### Fixed
- **Layer-2 Pre-Roll Wake Retention Guard (`const.py`, `conversation.py`)**: Added `is_preroll_wake_retained` so canonical-prefix STT drift recovery only applies when the opening of the full-stream transcript still retains phonetic or token similarity with the wake phrase, preventing unrelated bystander conversations from being prefixed and approved after false Layer-1 triggers.
- **Single-Letter Initial Rejection & Interrogative Drift Rule (`const.py`)**: Clarified `make_llm_initial_prompt` so bare single-letter initials without the target name or surname are rejected as non-addressed speech, while common STT interrogative drift on an opening greeting before a direct second-person question is recognized.

## [0.8.5] - 2026-11-07

### Fixed
- **Post-Wake Listening Window After Wake-Word Tail Spill (`stt.py`, `const.py`)**: When a wake word's trailing syllable spills up to `0.6s` past the `2.0s` pre-roll boundary and speculative verification confirms a wake-only prefix (`is_wake_and_pause_turn`), command VAD (`in_speech`) is reset once the wake tail subsides so users waiting for the listening LED ring (`StreamingSpeechVerified`) receive the full `5.0s` post-wake pause window instead of being cut off after `1.2s` of end-of-speech silence.
- **Fast-Abort Accounting on Empty Speculative Transcripts (`stt.py`)**: Incremented `eval_state["completed_count"]` when `_transcribe_partial_slice` returns an empty transcript (`""`) so unverified non-speech noise triggers abort after `1.5s` (`UNVERIFIED_INITIAL_SPEECH_TIMEOUT_SECONDS`) instead of holding the microphone open for `5.0s`.

## [0.8.4] - 2026-11-07

### Fixed
- **Speculative Pre-Roll `chunk_queue` Burst Capacity (`stt.py`)**: Increased `chunk_queue` capacity from `128` to `512` chunks (`5.12s` of 10ms `MicroVadSpeexEnhancer` frames) so synchronous 200-chunk (`2.0s`, `64,000`-byte) pre-roll bursts arriving from Home Assistant's `AssistPipeline` never hit `QueueFull` at chunk `128` (`1.28s`) and drop the wake word before `_speculative_verification_loop` begins draining the queue.
- **Post-Preroll Tail Verification for Wake-and-Pause Turns (`stt.py`)**: Enabled a single post-preroll speculative evaluation (`2.8s`) when the `2.0s` pre-roll contained high-energy speech (`>= 1.35x` speech RMS threshold) even if the user immediately pauses into silence after the wake word.

## [0.8.3] - 2026-11-02

### Fixed
- **Strict Session Isolation Across Wake-Word Turns & Slot Switches (`conversation.py`, `stt.py`)**: Isolated new wake-word sessions (`is_followup=False`) and assistant slot switches (`Slot 1 <-> Slot 2`) by purging stale prior-session turns from Home Assistant's 5-minute `ChatLog` cache and resetting `AssistSatelliteEntity._conversation_id` when follow-up windows expire or turns complete without opening a follow-up window.
- **Recent Recording Protection in Audio Archiver (`stt.py`)**: Updated `_async_save_recorded_audio` 200-file pruning so the newly written `.wav`/`.json` pair and the 20 most recent captures are protected from immediate empty-transcript pruning when 200 older non-empty recordings exist.

## [0.8.2] - 2026-10-31

### Fixed
- **Watchdog Follow-Up Speech-End Transition Verification (`test_watchdog_loop.nim`)**: Added regression coverage verifying that `FollowUp` speech-end transitions through `rsVerifying` before `rsThinking`.
- **Gatekeeper Phonetic Expansion Cleanup (`const.py`)**: Simplified runtime phonetic variant generation to use strictly generic orthographic and homophone rules without persona-specific initialism heuristics.
- **GitHub Actions CI Consolidation (`ci.yml`)**: Inlined Linux unit test and ESP32 compilation verification steps in GitHub Actions across Nim 2.2.8 and 2.2.10.

## [0.8.1] - 2026-10-25

### Fixed
- **End-of-Stream TTS Playback Drain & Cutoff Elimination (`resampler_speaker`, `i2s_audio_speaker`, `voice_assistant`)**: Fixed premature truncation of the final ~350–450ms of TTS replies caused by `VoiceAssistant::RESPONSE_FINISHED` calling `speaker_->stop()` before the resampler transfer buffer and I2S DMA descriptors finished draining. `ResamplerSpeaker::has_buffered_data()` now tracks `resampler_has_inflight_data_` until `AudioResampler::resample()` reaches `AudioResamplerState::FINISHED`, `I2SAudioSpeaker::has_buffered_data()` tracks `has_inflight_audio_` across `audio_source` and `pending_real_buffers`, and `VoiceAssistant` calls `speaker_->finish()` for graceful drain.
- **Speaker Buffer Capacity & Resampler Task Priority**: Increased `VoiceAssistant` `SPEAKER_BUFFER_SIZE` from `16 KB` (`512ms`) to `64 KB` (`2,048ms` in PSRAM), raised `RESAMPLER_TASK_PRIORITY` from `1` to `5`, and configured `buffer_duration: 500ms` on `board_speaker` to absorb Wi-Fi jitter.
- **Post-Utterance Chime & Processing Loop on Speculative Verification (`respeaker_xvf3800.yaml`)**: Triggered the post-utterance chime and processing sound loop in `on_stt_end` when transitioning directly from `STREAMING_SPEECH_VERIFIED` to `PROCESSING`.
- **Follow-Up Turn Context & Verification Gate (`conversation.py`, `stt.py`, `nim_esphome_satellite.nim`)**: Passed prior user turn and assistant reply context into follow-up gatekeeper prompts, routed `FollowUp` speech-end through `Verifying` before playing processing sounds, and only incremented speculative `completed_count` on successful classification so network timeouts do not prematurely trigger ambient fast-abort.

## [0.8.0] - 2026-10-18

### Added
- **Speculative Streaming STT Proxy & Sliding-Window Intent Gatekeeper**: Added `custom_components/esphome_satellite/stt.py` wrapping downstream STT engines (`faster-whisper` / Wyoming) with a 2.0-second pre-roll ring buffer, sliding-window speculative wake-word verification every 1.0s, and early abort of unverified ambient chatter.
- **Pluggable OpenAI-Compatible LLM Gatekeeper Engine**: Added `llm_client.py` and `client_factory.py` supporting local OpenAI-compatible chat completion endpoints (e.g., `llama.cpp` / `stheno-8b`) alongside ModernBERT System 1 classifiers, with structured JSON verification and multi-turn conversation history awareness.
- **`StreamingSpeechVerified` Reified Typestate & Hardware LED Binding**: Added `StreamingSpeechVerified` state to `satellite_fsm.nim` and `nim_esphome_satellite.nim` so the wake chime and active listening LED ring trigger immediately mid-utterance as soon as speculative STT verifies addressing.
- **Dynamic Runtime Phonetic & Homophone Expansion**: Added runtime phonetic and multi-word homophone variant generation (`const.py`) for user-configured wake phrases without hardcoded wake word lists or regex pre-filters.
- **Microphone Stream WAV Archival & Pipeline Replay Tool**: Added automatic WAV + JSON metadata recording of captured audio streams and `scripts/replay_pipeline.py` for deterministic offline regression testing.
- **Numeric Wake Cutoff Configuration Entities**: Replaced coarse sensitivity dropdowns with fine-grained numeric probability cutoff sliders (`0.05–0.99`) per assistant slot.

### Changed
- **64-Tap Polyphase Decimation & Soft-Knee Audio DSP (`audio_dsp.nim`)**: Removed high-pass filter thinning, fixed 48 kHz stereo envelope tracking rate, softened compressor knee/ratio, and upgraded the 48 kHz-to-16 kHz resampler to a 64-tap windowed-sinc filter.
- **Extended Speech Watchdog & Recording Window**: Increased satellite active-speech hardware timeout to 15.0s (`30.0s` hard ceiling) and `MAX_RECORDING_TIMEOUT_SECONDS` to `16.0s` (`2.0s` pre-roll + `14.0s` live speech).

### Fixed
- **Multi-Turn Follow-Up Dialogue Preservation**: Skipped the 2.0s TTS-era pre-roll on follow-up streams (`is_followup_stream`), calibrated adaptive VAD on the 0.4s post-TTS room floor (`SPEECH_RMS_THRESHOLD = 550.0`, `SPEECH_ONSET_CONSEC_CHUNKS = 5`), gated follow-up window activation on actual TTS audio playback, and preserved verified wake context across downstream LLM delegation.
- **Full-Stream STT Drift Recovery**: Recovered verified wake-word prefix when full-stream Whisper re-transcription drifts on the wake phrase after speculative verification already succeeded.
- **Idle Cancellation & Slot Precedence**: Ignored local cancellation wake words while in `Idle` state (`cutoff = 0.55`), prevented slot resolution self-overwrite, and added idle chunk timeouts to prevent queue deadlocks.

## [0.7.0] - 2026-10-09

### Added
- **Verifying Typestate & Silent Ambient Rejection**: Introduced explicit `rsVerifying` typestate to the satellite finite state machine adhering to the Reified Event-Typestate architectural invariants. Isolates audio capture and speech recognition from intent execution, holding in verification until an authoritative confirmation is received. Ambient utterances rejected by System 1 are silently dismissed to idle with zero audio or visual disruption.
- **System 1 Gatekeeper Conversation Integration**: Real-time semantic addressing evaluation using ModernBERT / Laya System 1 embeddings to classify captured utterances as either `addressed` or `ambient`. Features dynamic phonetic rider instructions recognizing ASR approximations (e.g. "Mr. Clamonds", "Mr. Clamance", "Clemons").
- **Deferred Physical Feedback**: Deferred wake chime playback and active LED animation until System 1 verification completes. Pre-verification audio capture (`Listening`, `Verifying`) remains visually and acoustically dark, eliminating false-trigger distractions from ambient noise or room conversation.
- **Chime-Then-Processing Audio Chaining**: Seamlessly sequences wake chime acknowledgment followed by the typewriter processing loop via `play_chime_then_processing` upon intent verification.
- **Home Assistant Gatekeeper Configuration**: Fully configurable System 1 URL and bearer authentication token in Home Assistant with options flow support and custom component packaging.

### Fixed
- **OptionsFlow Property Setter**: Resolved Home Assistant `AttributeError` caused by assigning to the read-only `config_entry` property on options flows.
- **Default System 1 Configuration**: Eliminated hardcoded private LAN hostnames and authentication tokens, standardizing on user-configurable settings with secure default fallbacks.

## [0.6.1] - 2026-09-14

### Added
- TLV320AIC3104 Headphone and Lineout DAC Routing: Full initialization and volume control of all DAC output stages (HPLOUT, HPROUT, LEFT_LOP, RIGHT_LOP) enabling amplified audio output to the 3.5mm stereo jack and line-out stages.
- Dedicated Headphone Volume Slider: Added `Hardware: Headphone Volume` entity exposing dedicated analog attenuation with zero-volume mute power-down.
- DMA Playback Stream Lease Tracker: Bounded lease tracking and inactivity stall protection in Nim with signed delta modular arithmetic (`diffMs`) protecting against multi-core FreeRTOS timer jitter.
- Visual Section Divider Headers: Embedded text sensor divider headers for Slot 1, Slot 2, Hardware, Voice, and System grouping entities cleanly on the Home Assistant device page.
- Strong Symbol Linkage Architecture: Converted all Nim C ABI exports from weak to strong references across adapter headers, ensuring Nim state machines, audio DSP, and hardware routines are extracted from the static archive and linked into the final executable.
- Event-Driven Audio Lifecycle: Added `on_tts_stream_end` handling and tuned speaker timeout from never to 500ms, enabling clean voice assistant completion and immediate wake word re-arming without hanging in response finished state.
- Remote OTA Update Architecture: Onboard web server and Home Assistant update entity integration enabling one-click OTA flashing from remote GitHub binaries.
- Dynamic Web Server Update Banner: Embedded interactive banner on the device web page showing remote update status, current version, and an Install OTA Update trigger with countdown and auto-reconnect.
- Global OTA State Listener: Attached listener to ESPHome OTA global callback ensuring microWakeWord inference task suspension and state machine transitions to rsUpdating during all OTA operations, preventing Core 1 flash cache panics.
- Live Clemens Probability Monitor: 250ms diagnostic telemetry logging peak and rolling average probability scores alongside active cutoffs.
- Diagnostic Firmware Sensors: Added System: Firmware Update Available binary sensor and System: Installed Firmware Version and System: Latest Firmware Version text sensors.

### Changed
- Home Assistant entity categorization overhauled across Controls, Configuration, and Diagnostic cards, moving all everyday Voice and Hardware controls into Controls.
- Slot 2 audio previews (wake chime, processing sound, cancel sound) play through the onboard speaker with independent volume controls without requiring Slot 2 to be active.
- Home Assistant entity categories and friendly names organized with standardized prefixes (Slot 1, Slot 2, Voice, Hardware, System).
- Reordered boot initialization ensuring custom models, probability cutoffs, and sliding window sizes are configured before microWakeWord start.

## [0.6.0] - 2026-09-09

### Added
- Independent Assistant Profiles: Multi-slot runtime architecture enabling discrete audio, volume, and wake word configurations for Assistant Slot 1 and Assistant Slot 2 directly in Home Assistant.
- Dynamic Acoustic Equalization: Added `Extreme sensitivity` tier (0.45x cutoff scaling), runtime dynamic `Speech: Wake Window Size` configuration (2-5 frames), and runtime dynamic `Speech: Mic Pre-Gain Boost` slider (0-12 dB) to improve detection for quieter and higher-pitched vocal ranges.
- Synthetic Wake Word Corpus Generator & Trainer: Added `scripts/generate_wakeword_corpus.py` supporting ElevenLabs API (cloud neural synthesis and Instant Voice Cloning), local macOS `say` system voices, and F5-TTS zero-shot flow-matching synthesis. Features demographic voice balancing, combinatorial phonetic variations, and additive multi-voice composition.
- Web Installer microWakeWord Integration: Added guidance callout and README links on the web flashing page to assist users in generating and training custom wake word models.
- Discrete Partition Flashing: Preserved NVS settings, Wi-Fi credentials, and Home Assistant entity states across web flasher firmware updates.

### Changed
- Route wake-word triggering through the active assistant slot profile, ensuring independent sound and volume settings apply per assistant.
- Guaranteed Slot 1 precedence when both assistant slots share the same wake phrase.
- Reset conversation button (`Speech: Reset Conversation History`) now immediately aborts in-flight voice assistant pipelines and halts active sound playback.
- Synchronized watchdog and connection timeout cancel playback to eliminate race conditions between cancel audio output and microphone capture.

## [0.5.0] - 2026-09-08

### Added
- Explicit `Cancelling` typestate in Nim state supervisor (`SatelliteFSM`) preventing wake word or VAD re-triggering while cancel chime plays.
- Bounded audio hardware and network watchdog timeouts across all states (`Woken`: 2s, `Listening`: 10s, `Thinking`: 20s, `Replying`: 60s, `Cancelling`: 1.5s, `FollowUp`: 5s, `Alerting`: 5m, `Announcing`: 30s, `Updating`: 5m) preventing stuck states.
- Dedicated `set_on_cancel_finished` callback in `PcmSoundPlayer` ensuring clean wake word re-arming only after cancel audio completes.
- Native Nim cancellation phrase matcher detecting voice assistant abort intents ("stop", "nevermind", "never mind", "abort", "cancel", "dismiss", "quit", "silence", "quiet", "shut up") with punctuation stripping and whole-word boundary awareness.
- Sound playback guard preserving cancel sound audio from being cut off early by voice assistant teardown events.
- Rich sound preset library featuring Modern Minimalist (`Modern Chime`, `Crystal Glass`, `Clockwork`) and Organic Acoustic (`Warm Kalimba`, `Meditation Bell`, `Water Droplets`, and vintage `Typewriter`) options for wake chimes and processing sound feedback loops.
- Dedicated partition flashing support for preset wake chimes (`chime_data` at `0x390000`) and processing sounds (`sound_data` at `0x370000`) in ESP-Web-Tools web installer.
- Runtime template entity support in ESPHome YAML for `select.wake_chime_sound` and `select.processing_sound` with new audio presets.
- In-browser **Erase Device (Factory Reset)** button powered by WebSerial and `esptool-js` to wipe flash memory, cached Wi-Fi credentials, and NVS partitions before flashing.
- Persistent **Next Steps: Connecting to Home Assistant** guide on the installer page and interactive post-installation success modal with direct Home Assistant linking.

### Changed
- Replaced `Warm Kalimba` wake chime and cancel sound with authentic, resonant steel-tine Hokema Sansula acoustic recordings under CC0 1.0 Universal license.
- Replaced arbitrary YAML delays with event-driven playback completion and typestate transitions.

### Removed
- Orphaned `@esphome-satellite/trainer` experimental in-browser trainer subproject and obsolete TypeScript CI job.
- Redundant `scripts/build.sh` script in favor of comprehensive `scripts/test.sh` runner.

## [0.4.0] - 2026-09-06

### Added
- Multi-slot wake word web installer supporting up to 3 concurrent microWakeWord models flashed to dedicated partitions (`0x3B0000`, `0x3F0000`, `0x430000`).
- Integrated client-side in-browser wake word neural network trainer with acoustic feature synthesis, live epoch/loss/accuracy metrics, and `.tflite` model export.
- Wake chime selector (`Bell Ping`, `Modern Chime`, `Marimba`, `Subtle Beep`, `Silent`, `Custom Chime Audio`) with live Web Audio API previews and custom chime partition flashing (`chime_data` at `0x390000`).
- Firmware installation readiness gating with warning alerts preventing flashing while training or before required models are uploaded.
- Firmware `select.wake_chime_sound` template entity and YAML package substitution for runtime chime configuration.

## [0.3.1] - 2026-09-06

### Fixed
- Audio resampling tests and context assertions in test runner.

## [0.3.0] - 2026-09-06

### Added
- ESP-Web-Tools web installer interface with dynamic manifest generation and custom audio flash support.

## [0.2.0] - 2026-09-06

### Added
- 6 extended satellite lifecycle states:
  - `Muted`: Privacy switch / mute state that cleanly ignores wake-word events and blocks microphone capture.
  - `FollowUp`: Continuous conversation mode keeping the session open for multi-turn dialogue without repeating the wake word.
  - `PlayingMedia`: Media playback state with audio ducking support upon wake-word trigger.
  - `Alerting`: Active timer/alarm ringing with dedicated dismissal transitions.
  - `Announcing`: Server push broadcast handling for TTS notifications.
  - `Updating`: Over-The-Air (OTA) firmware update protection blocking interrupts during flash writes.
- Compile-time invariant test suite enforcing that illegal transitions (e.g. waking while Muted, Updating, or in ConnectionError) fail at compile time.
- Automated release workflow in GitHub Actions triggered on version bumps in `esphome_satellite.nimble`.

### Changed
- Renamed package and repository to `esphome-satellite` for clean, discoverable integration with ESPHome.
- Updated minimum `nim_esphome` requirement to `>= 0.2.0`.
- Standardized test suites to use generic wake words (`hey assistant`, `assistant`).
- Reframed project description and documentation around its core value as an on-device state supervisor eliminating audio glitches and race conditions.

## [0.1.0] - 2026-09-06

### Added
- Initial release of compile-time verified voice satellite state machine for ESPHome.
- Core conversational state machine (`Idle`, `Woken`, `Listening`, `Thinking`, `Replying`) using `nim-typestates`.
- Interrupt handling for stop words during listening, thinking, and replying.
- Granular error recovery transitions (`SilentDismiss`, `PipelineError`, `ConnectionError`).
- High-performance zero-copy C ABI bridge (`nim_satellite_bridge.h`) and drop-in ESPHome YAML package.

[Unreleased]: https://github.com/axiomantic/esphome-satellite/compare/v0.4.0...HEAD
[0.4.0]: https://github.com/axiomantic/esphome-satellite/compare/v0.3.1...v0.4.0
[0.3.1]: https://github.com/axiomantic/esphome-satellite/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/axiomantic/esphome-satellite/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/axiomantic/esphome-satellite/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/axiomantic/esphome-satellite/releases/tag/v0.1.0
