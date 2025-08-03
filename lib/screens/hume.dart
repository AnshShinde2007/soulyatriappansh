import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_sound/flutter_sound.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class HumeScreen extends StatefulWidget {
  const HumeScreen({super.key});

  @override
  State<HumeScreen> createState() => _HumeScreenState();
}

class _HumeScreenState extends State<HumeScreen> {
  final recorder = FlutterSoundRecorder();
  WebSocketChannel? channel;
  String responseText = '';
  Map<String, double> expressionScores = {};
  bool isRecording = false;

  @override
  void initState() {
    super.initState();
    initRecorder();
  }

  Future<void> initRecorder() async {
    await recorder.openRecorder();
    await recorder.setSubscriptionDuration(const Duration(milliseconds: 100));
  }

  Future<void> startStreaming() async {
    // Get token from your Node.js server
    final res = await http.get(Uri.parse('http://localhost:3000/hume-token'));
    final accessToken = jsonDecode(res.body)['token'];

    // Connect WebSocket
    final uri = Uri.parse('wss://api.hume.ai/v0/evi/chat?access_token=$accessToken');
    channel = WebSocketChannel.connect(uri);

    // Send config to Hume
    channel!.sink.add(jsonEncode({
      "models": {"language": {"enabled": true}, "emotions": {"enabled": true}},
      "config": {
        "audio": {
          "encoding": "pcm_s16le",
          "sample_rate": 16000,
          "channels": 1
        }
      }
    }));

    // Listen for Hume responses
    channel!.stream.listen((data) {
      final decoded = jsonDecode(data);
      final messages = decoded['message'] ?? '';
      final emotions = decoded['emotions'] ?? [];

      setState(() {
        responseText = messages.toString();
        if (emotions.isNotEmpty) {
          expressionScores = {
            for (var e in emotions) e['name']: e['score'],
          };
        }
      });
    });

    // Start recording
    await recorder.startRecorder(
      codec: Codec.pcm16,
      numChannels: 1,
      sampleRate: 16000,
    );

    setState(() => isRecording = true);

    // FlutterSoundRecorder does not support direct audio streaming.
    // To stream audio, consider using the `mic_stream` package or another plugin that provides raw PCM audio stream.
    // For now, this section is commented out to avoid errors.
    // Example with mic_stream (after adding mic_stream to pubspec.yaml):
    //
    // import 'package:mic_stream/mic_stream.dart';
    // Stream<List<int>>? micStream = await MicStream.microphone(
    //   audioSource: AudioSource.DEFAULT,
    //   sampleRate: 16000,
    //   channelConfig: ChannelConfig.CHANNEL_IN_MONO,
    //   audioFormat: AudioFormat.ENCODING_PCM_16BIT,
    // );
    // micStream?.listen((buffer) {
    //   if (channel != null && buffer != null) {
    //     channel!.sink.add(buffer);
    //   }
    // });
  }

  Future<void> stopStreaming() async {
    await recorder.stopRecorder();
    channel?.sink.close();
    setState(() => isRecording = false);
  }

  @override
  void dispose() {
    recorder.closeRecorder();
    channel?.sink.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hume AI')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: isRecording ? stopStreaming : startStreaming,
              child: Text(isRecording ? 'Stop' : 'Start'),
            ),
            const SizedBox(height: 20),
            Text('Message: $responseText'),
            const SizedBox(height: 20),
            Text('Expression Scores:'),
            ...expressionScores.entries.map((e) =>
              Text('${e.key}: ${(e.value * 100).toStringAsFixed(2)}%'))
          ],
        ),
      ),
    );
  }
}
