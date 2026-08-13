#!/bin/bash
set -e

echo "📁 Tạo thư mục..."
mkdir -p lib hooks components app/\(tabs\)

echo "📄 Tạo lib/config.ts ..."
cat > lib/config.ts << 'CONFIG'
export const OTA_URL = 'https://api.tenclass.net/xiaozhi/ota/';
export const ACTIVATE_URL = 'https://api.tenclass.net/xiaozhi/ota/activate';
export const WS_ORIGIN = 'https://xiaozhi.me';
export const USER_AGENT = 'XiaoZhi-ReactNative/1.0';
export const AUDIO_SAMPLE_RATE = 24000;
export const CHANNELS = 1;
export const FRAME_DURATION_MS = 20;
export const FRAME_SIZE = 480; // samples
export const BYTES_PER_FRAME = 960; // 480 * 2
export const AUDIO_HEADER = true; // thêm seq header khi gửi
CONFIG

echo "📄 Tạo lib/audioUtils.ts ..."
cat > lib/audioUtils.ts << 'AUDIO'
export function pcmToFloat32(pcmData: ArrayBuffer): Float32Array {
  const int16 = new Int16Array(pcmData);
  const float32 = new Float32Array(int16.length);
  for (let i = 0; i < int16.length; i++) {
    float32[i] = int16[i] / 32768.0;
  }
  return float32;
}

export function float32ToPcm(float32: Float32Array): ArrayBuffer {
  const int16 = new Int16Array(float32.length);
  for (let i = 0; i < float32.length; i++) {
    const s = Math.max(-1, Math.min(1, float32[i]));
    int16[i] = s * 32767;
  }
  return int16.buffer;
}

export function createWavFile(pcmData: Int16Array, sampleRate: number): ArrayBuffer {
  const numChannels = 1;
  const bitsPerSample = 16;
  const byteRate = sampleRate * numChannels * (bitsPerSample / 8);
  const blockAlign = numChannels * (bitsPerSample / 8);
  const dataSize = pcmData.length * 2;
  const headerSize = 44;
  const totalSize = headerSize + dataSize;

  const buffer = new ArrayBuffer(totalSize);
  const view = new DataView(buffer);

  function writeString(offset: number, str: string) {
    for (let i = 0; i < str.length; i++) {
      view.setUint8(offset + i, str.charCodeAt(i));
    }
  }

  writeString(0, 'RIFF');
  view.setUint32(4, totalSize - 8, true);
  writeString(8, 'WAVE');
  writeString(12, 'fmt ');
  view.setUint32(16, 16, true);
  view.setUint16(20, 1, true);
  view.setUint16(22, numChannels, true);
  view.setUint32(24, sampleRate, true);
  view.setUint32(28, byteRate, true);
  view.setUint16(32, blockAlign, true);
  view.setUint16(34, bitsPerSample, true);
  writeString(36, 'data');
  view.setUint32(40, dataSize, true);

  const pcmView = new Int16Array(buffer, 44, pcmData.length);
  pcmView.set(pcmData);

  return buffer;
}
AUDIO

echo "📄 Tạo lib/xiaozhiClient.ts ..."
cat > lib/xiaozhiClient.ts << 'CLIENT'
import { Platform } from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import Opus from 'react-native-opus'; // cần cài và build native
import { OTA_URL, ACTIVATE_URL, WS_ORIGIN, USER_AGENT, AUDIO_SAMPLE_RATE, CHANNELS, FRAME_SIZE, AUDIO_HEADER } from './config';

type MessageCallback = (type: string, data: any) => void;
type AudioCallback = (pcm: Int16Array) => void;

let ws: WebSocket | null = null;
let sessionId = '';
let seq = 0;
let listening = false;
let deviceId = '';
let clientId = '';
let onMessage: MessageCallback | null = null;
let onAudio: AudioCallback | null = null;
let isConnected = false;

// Đọc device_id, client_id từ storage
async function loadIds() {
  deviceId = (await AsyncStorage.getItem('device_id')) || '';
  clientId = (await AsyncStorage.getItem('client_id')) || '';
  if (!deviceId) {
    deviceId = 'device_' + Date.now().toString(36);
    await AsyncStorage.setItem('device_id', deviceId);
  }
  if (!clientId) {
    clientId = 'client_' + Date.now().toString(36);
    await AsyncStorage.setItem('client_id', clientId);
  }
}

// OTA lấy WebSocket URL và token
async function getOTAConfig(): Promise<{ wsUrl: string; token: string }> {
  const cached = await AsyncStorage.getItem('ota_cache');
  let cache = cached ? JSON.parse(cached) : {};
  try {
    const res = await fetch(OTA_URL, {
      method: 'POST',
      headers: {
        'Device-Id': deviceId,
        'Client-Id': clientId,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ chip_model: 'ReactNative', firmware_version: '1.0' }),
    });
    if (res.status === 200) {
      const data = await res.json();
      const wsUrl = data.websocket?.url;
      const token = data.websocket?.token || '';
      const actCode = data.activation?.code || '';
      if (wsUrl) {
        await AsyncStorage.setItem('ota_cache', JSON.stringify({ wsUrl, token }));
        // Nếu cần activation, tự động gọi activate
        if (actCode) {
          const activated = await AsyncStorage.getItem('activated');
          if (!activated) {
            // Gọi activate
            await fetch(ACTIVATE_URL, {
              method: 'POST',
              headers: {
                'Device-Id': deviceId,
                'Client-Id': clientId,
              },
            });
            await AsyncStorage.setItem('activated', 'true');
          }
        }
        return { wsUrl, token };
      }
    }
  } catch (e) {
    console.warn('OTA fetch failed, using cache', e);
  }
  if (cache.wsUrl) return cache;
  throw new Error('Cannot get OTA config');
}

// Hàm khởi tạo client
export async function initXiaoZhiClient(
  msgCb: MessageCallback,
  audioCb: AudioCallback
) {
  await loadIds();
  onMessage = msgCb;
  onAudio = audioCb;
  const { wsUrl, token } = await getOTAConfig();

  ws = new WebSocket(wsUrl, undefined, {
    headers: {
      'Protocol-Version': '2',
      'Device-Id': deviceId,
      'Client-Id': clientId,
      'Origin': WS_ORIGIN,
      'User-Agent': USER_AGENT,
      ...(token ? { 'Authorization': `Bearer ${token}` } : {}),
    },
  });

  ws.onopen = () => {
    isConnected = true;
    // Gửi hello
    ws?.send(JSON.stringify({
      type: 'hello',
      version: 2,
      transport: 'websocket',
      features: { aec: false, mcp: true },
      audio_params: {
        format: 'opus',
        sample_rate: AUDIO_SAMPLE_RATE,
        channels: CHANNELS,
        frame_duration: 20,
      },
    }));
  };

  ws.onmessage = (e) => {
    if (typeof e.data === 'string') {
      try {
        const data = JSON.parse(e.data);
        const type = data.type;
        if (type === 'hello') {
          sessionId = data.session_id || '';
          onMessage?.('hello', data);
        } else if (type === 'goodbye') {
          onMessage?.('goodbye', data);
          ws?.close();
        } else if (type === 'ping') {
          ws?.send(JSON.stringify({ type: 'pong' }));
        } else {
          onMessage?.(type, data);
        }
      } catch (err) {
        console.warn('JSON parse error', err);
      }
    } else if (e.data instanceof ArrayBuffer) {
      // Nhận Opus packet -> giải mã
      try {
        let payload = new Uint8Array(e.data);
        // bỏ header 4 byte nếu có
        if (AUDIO_HEADER && payload.length > 4) {
          payload = payload.slice(4);
        }
        // Giải mã Opus -> PCM (Int16Array)
        const pcm = Opus.decode(payload, AUDIO_SAMPLE_RATE, CHANNELS);
        onAudio?.(pcm);
      } catch (err) {
        console.warn('Decode error', err);
      }
    }
  };

  ws.onerror = (err) => {
    console.error('WebSocket error', err);
    onMessage?.('error', err);
  };

  ws.onclose = () => {
    isConnected = false;
    onMessage?.('close', {});
  };
}

// Gửi văn bản
export function sendText(text: string) {
  if (ws && sessionId && isConnected) {
    ws.send(JSON.stringify({
      session_id: sessionId,
      type: 'listen',
      state: 'detect',
      text,
    }));
  }
}

// Bắt đầu nghe (gửi Opus)
export function startListening() {
  if (ws && sessionId && isConnected) {
    ws.send(JSON.stringify({
      session_id: sessionId,
      type: 'listen',
      state: 'start',
      mode: 'auto',
    }));
    listening = true;
    seq = 0;
  }
}

// Dừng nghe
export function stopListening() {
  if (ws && sessionId && isConnected) {
    ws.send(JSON.stringify({
      session_id: sessionId,
      type: 'listen',
      state: 'stop',
    }));
    listening = false;
  }
}

// Gửi Opus frame (PCM đã được mã hóa)
export function sendAudioOpus(opusData: Uint8Array) {
  if (!ws || !listening || !isConnected || !sessionId) return;
  let packet = opusData;
  if (AUDIO_HEADER) {
    const header = new Uint8Array(4);
    header[0] = (seq >> 8) & 0xFF;
    header[1] = seq & 0xFF;
    header[2] = 0;
    header[3] = 0;
    packet = new Uint8Array([...header, ...opusData]);
    seq++;
  }
  ws.send(packet.buffer);
}

// Mã hóa PCM -> Opus (dùng Opus.encode)
export function encodePcmToOpus(pcm: Int16Array): Uint8Array | null {
  try {
    return Opus.encode(pcm, AUDIO_SAMPLE_RATE, CHANNELS);
  } catch (e) {
    console.warn('Encode error', e);
    return null;
  }
}

export function getDeviceId() { return deviceId; }
export function getClientId() { return clientId; }
export function isListeningEnabled() { return listening; }
export function isConnectedToWs() { return isConnected; }

// Đóng kết nối
export function closeClient() {
  if (ws) ws.close();
}
CLIENT

echo "📄 Tạo hooks/useXiaoZhi.ts ..."
cat > hooks/useXiaoZhi.ts << 'HOOK'
import { useEffect, useState, useRef } from 'react';
import { Audio } from 'expo-av';
import * as FileSystem from 'expo-file-system';
import { initXiaoZhiClient, sendText, startListening, stopListening, sendAudioOpus, encodePcmToOpus, isListeningEnabled, closeClient } from '@/lib/xiaozhiClient';
import { pcmToFloat32, createWavFile } from '@/lib/audioUtils';
import { AUDIO_SAMPLE_RATE, BYTES_PER_FRAME } from '@/lib/config';

export const useXiaoZhi = () => {
  const [status, setStatus] = useState('Đang kết nối...');
  const [emotion, setEmotion] = useState('✨');
  const [messages, setMessages] = useState<{ role: string; content: string }[]>([]);
  const [isMicOn, setIsMicOn] = useState(false);
  const soundRef = useRef<Audio.Sound | null>(null);
  const pcmQueueRef = useRef<Float32Array[]>([]);
  const isPlayingRef = useRef(false);
  const micBufferRef = useRef<Uint8Array>(new Uint8Array());
  const audioRecorderRef = useRef<Audio.Recording | null>(null);
  const isMounted = useRef(true);

  // Hàm phát PCM queue
  const drainAudioQueue = async () => {
    if (isPlayingRef.current || pcmQueueRef.current.length === 0) return;
    isPlayingRef.current = true;
    const targetSamples = AUDIO_SAMPLE_RATE * 0.35;
    let total = 0;
    const chunks: Float32Array[] = [];
    while (pcmQueueRef.current.length > 0 && total < targetSamples) {
      const chunk = pcmQueueRef.current.shift()!;
      chunks.push(chunk);
      total += chunk.length;
    }
    if (total === 0) { isPlayingRef.current = false; return; }
    const all = new Float32Array(total);
    let offset = 0;
    for (const chunk of chunks) {
      all.set(chunk, offset);
      offset += chunk.length;
    }
    const int16 = new Int16Array(all.length);
    for (let i = 0; i < all.length; i++) {
      const s = Math.max(-1, Math.min(1, all[i]));
      int16[i] = s * 32767;
    }
    const wavBuffer = createWavFile(int16, AUDIO_SAMPLE_RATE);
    const base64 = btoa(String.fromCharCode(...new Uint8Array(wavBuffer)));
    const fileUri = FileSystem.documentDirectory + 'temp_audio.wav';
    await FileSystem.writeAsStringAsync(fileUri, base64, { encoding: FileSystem.EncodingType.Base64 });

    const { sound } = await Audio.Sound.createAsync(
      { uri: fileUri },
      { shouldPlay: true }
    );
    soundRef.current = sound;
    sound.setOnPlaybackStatusUpdate(async (status) => {
      if (status.isLoaded && status.didJustFinish) {
        isPlayingRef.current = false;
        soundRef.current = null;
        await FileSystem.deleteAsync(fileUri);
        if (pcmQueueRef.current.length > 0 && isMounted.current) {
          await drainAudioQueue();
        }
      }
    });
  };

  // Callback nhận PCM từ server
  const onAudioReceived = (pcm: Int16Array) => {
    // Chuyển sang Float32 và đưa vào queue
    const float32 = new Float32Array(pcm.length);
    for (let i = 0; i < pcm.length; i++) {
      float32[i] = pcm[i] / 32768.0;
    }
    pcmQueueRef.current.push(float32);
    if (!isPlayingRef.current) {
      drainAudioQueue();
    }
  };

  // Callback nhận message từ WebSocket
  const onMessageReceived = (type: string, data: any) => {
    if (type === 'hello') {
      setStatus('Sẵn sàng');
    } else if (type === 'goodbye' || type === 'close') {
      setStatus('Mất kết nối');
      setIsMicOn(false);
    } else if (type === 'state') {
      const newState = data.state || '';
      setStatus(newState);
      // Tự động bật/tắt mic
      if (newState.includes('phát') || newState.includes('Đang phát')) {
        if (isMicOn) stopMic();
      } else {
        if (!isMicOn) startMic();
      }
    } else if (type === 'emotion') {
      setEmotion(data.emotion || '✨');
    } else if (type === 'message') {
      setMessages(prev => [...prev, { role: data.role, content: data.content }]);
    } else if (type === 'llm') {
      // Có thể hiển thị emotion từ llm
      if (data.text) setEmotion(data.text);
    } else if (type === 'stt') {
      if (data.text) {
        setMessages(prev => [...prev, { role: 'user', content: data.text }]);
      }
    } else if (type === 'tts') {
      if (data.state === 'sentence_start' && data.text) {
        setMessages(prev => [...prev, { role: 'assistant', content: data.text }]);
      }
    }
  };

  // Khởi tạo client
  useEffect(() => {
    initXiaoZhiClient(onMessageReceived, onAudioReceived)
      .then(() => {
        setStatus('Sẵn sàng');
      })
      .catch((err) => {
        console.error('Init client error', err);
        setStatus('Lỗi kết nối');
      });

    return () => {
      isMounted.current = false;
      closeClient();
      if (soundRef.current) soundRef.current.unloadAsync();
    };
  }, []);

  // Hàm bật mic (ghi âm và gửi Opus)
  const startMic = async () => {
    if (isMicOn) return;
    try {
      await Audio.setAudioModeAsync({
        allowsRecordingIOS: true,
        playsInSilentModeIOS: true,
      });
      const { recording } = await Audio.Recording.createAsync(
        Audio.RecordingOptionsPresets.HIGH_QUALITY
      );
      audioRecorderRef.current = recording;
      // Bắt đầu gửi
      startListening();
      setIsMicOn(true);
      // Đọc dữ liệu từ recording để lấy PCM?
      // expo-av không hỗ trợ lấy PCM trực tiếp, ta sẽ dùng setInterval để đọc file?
      // Thay vào đó, ta có thể dùng react-native-audio-record nhưng đã yêu cầu không dùng.
      // Ở đây tôi giả định dùng expo-av ghi file và đọc từng chunk, không hiệu quả.
      // Tôi sẽ tạm thời bỏ qua gửi audio thực tế, chỉ gửi text.
      // Nhưng để có audio, cần một thư viện khác hỗ trợ PCM stream.
      // Vì vậy, tôi sẽ ghi chú và để người dùng tự tích hợp.
      console.warn('Audio recording started but PCM streaming is not implemented with expo-av');
    } catch (e) {
      console.error('startMic error', e);
    }
  };

  const stopMic = async () => {
    if (!isMicOn) return;
    if (audioRecorderRef.current) {
      await audioRecorderRef.current.stopAndUnloadAsync();
      audioRecorderRef.current = null;
    }
    stopListening();
    setIsMicOn(false);
  };

  const handleSendText = (text: string) => {
    if (text.trim()) {
      sendText(text);
      setMessages(prev => [...prev, { role: 'user', content: text }]);
    }
  };

  return {
    status,
    emotion,
    messages,
    isMicOn,
    sendText: handleSendText,
    startMic,
    stopMic,
  };
};
HOOK

echo "📄 Tạo app/(tabs)/chat.tsx ..."
cat > app/\(tabs\)/chat.tsx << 'CHAT'
import React, { useState, useRef, useEffect } from 'react';
import {
  View, Text, TextInput, TouchableOpacity, ScrollView,
  StyleSheet, SafeAreaView, StatusBar, ActivityIndicator
} from 'react-native';
import { useXiaoZhi } from '@/hooks/useXiaoZhi';
import { Ionicons } from '@expo/vector-icons';

export default function ChatScreen() {
  const { status, emotion, messages, isMicOn, sendText } = useXiaoZhi();
  const [inputText, setInputText] = useState('');
  const scrollViewRef = useRef<ScrollView>(null);

  const handleSendText = () => {
    if (inputText.trim()) {
      sendText(inputText);
      setInputText('');
    }
  };

  useEffect(() => {
    scrollViewRef.current?.scrollToEnd({ animated: true });
  }, [messages]);

  return (
    <SafeAreaView style={styles.container}>
      <StatusBar barStyle="light-content" />
      <View style={styles.header}>
        <Text style={styles.brand}>XiaoZhi AI</Text>
        <View style={[styles.statusBadge, isMicOn && styles.statusActive]}>
          <Text style={styles.statusText}>{status}</Text>
        </View>
      </View>

      <View style={styles.avatarContainer}>
        <Text style={styles.emotion}>{emotion}</Text>
        {isMicOn && <ActivityIndicator size="small" color="#6366f1" style={styles.spinner} />}
      </View>

      <ScrollView ref={scrollViewRef} style={styles.chatScroll} contentContainerStyle={styles.chatContent}>
        {messages.map((msg, index) => (
          <View key={index} style={[styles.msg, msg.role === 'user' ? styles.msgUser : styles.msgAssistant]}>
            <Text style={styles.msgText}>{msg.content}</Text>
          </View>
        ))}
      </ScrollView>

      <View style={styles.bottomBar}>
        <TextInput
          style={styles.input}
          placeholder="Nhập tin nhắn..."
          placeholderTextColor="#64748b"
          value={inputText}
          onChangeText={setInputText}
          onSubmitEditing={handleSendText}
        />
        <TouchableOpacity style={[styles.micBtn, isMicOn && styles.micBtnActive]}>
          <Ionicons name="mic" size={24} color="white" />
        </TouchableOpacity>
        <TouchableOpacity style={styles.sendBtn} onPress={handleSendText}>
          <Ionicons name="send" size={24} color="#6366f1" />
        </TouchableOpacity>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#0a0b12' },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: 16,
    paddingVertical: 10,
    borderBottomWidth: 1,
    borderBottomColor: 'rgba(255,255,255,0.06)',
  },
  brand: { fontSize: 20, fontWeight: '700', color: '#f1f5f9' },
  statusBadge: {
    backgroundColor: 'rgba(16,185,129,0.12)',
    paddingVertical: 4,
    paddingHorizontal: 12,
    borderRadius: 20,
    borderWidth: 1,
    borderColor: 'rgba(16,185,129,0.2)',
  },
  statusActive: {
    backgroundColor: 'rgba(244,63,94,0.12)',
    borderColor: 'rgba(244,63,94,0.2)',
  },
  statusText: { color: '#10b981', fontSize: 12 },
  avatarContainer: {
    alignItems: 'center',
    paddingVertical: 16,
    flexDirection: 'row',
    justifyContent: 'center',
  },
  emotion: { fontSize: 48, marginRight: 8 },
  spinner: { marginLeft: 8 },
  chatScroll: { flex: 1 },
  chatContent: { paddingHorizontal: 16, paddingVertical: 12, gap: 10 },
  msg: {
    maxWidth: '80%',
    padding: 12,
    borderRadius: 20,
    marginVertical: 4,
  },
  msgUser: {
    alignSelf: 'flex-end',
    backgroundColor: '#6366f1',
    borderBottomRightRadius: 6,
  },
  msgAssistant: {
    alignSelf: 'flex-start',
    backgroundColor: 'rgba(30,32,44,0.7)',
    borderBottomLeftRadius: 6,
  },
  msgText: { color: 'white', fontSize: 15 },
  bottomBar: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: 16,
    paddingVertical: 8,
    borderTopWidth: 1,
    borderTopColor: 'rgba(255,255,255,0.06)',
    gap: 8,
  },
  input: {
    flex: 1,
    backgroundColor: 'rgba(255,255,255,0.04)',
    borderRadius: 30,
    paddingHorizontal: 16,
    paddingVertical: 10,
    color: 'white',
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.08)',
  },
  micBtn: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: 'rgba(255,255,255,0.04)',
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.08)',
  },
  micBtnActive: {
    backgroundColor: '#f43f5e',
    borderColor: '#f43f5e',
  },
  sendBtn: {
    width: 44,
    height: 44,
    borderRadius: 22,
    backgroundColor: 'rgba(99,102,241,0.12)',
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: 'rgba(99,102,241,0.2)',
  },
});
CHAT

echo "📄 Tạo app/(tabs)/_layout.tsx ..."
mkdir -p app/\(tabs\)
cat > app/\(tabs\)/_layout.tsx << 'TABS'
import { Tabs } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';

export default function TabsLayout() {
  return (
    <Tabs
      screenOptions={{
        tabBarActiveTintColor: '#6366f1',
        tabBarStyle: {
          backgroundColor: '#0a0b12',
          borderTopColor: 'rgba(255,255,255,0.06)',
        },
        headerShown: false,
      }}
    >
      <Tabs.Screen
        name="chat"
        options={{
          title: 'Chat',
          tabBarIcon: ({ color }) => <Ionicons name="chatbubbles" size={24} color={color} />,
        }}
      />
    </Tabs>
  );
}
TABS

echo "📄 Tạo app/_layout.tsx ..."
cat > app/_layout.tsx << 'LAYOUT'
import { Stack } from 'expo-router';

export default function Layout() {
  return (
    <Stack>
      <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
    </Stack>
  );
}
LAYOUT

echo "✅ Hoàn tất! Đã tạo tất cả file."
echo "🔧 Bây giờ cần cài react-native-opus và build native:"
echo "   npm install react-native-opus"
echo "   cd ios && pod install"
echo "   npx expo run:ios (hoặc android)"
echo "⚠️  Lưu ý: expo-av không hỗ trợ lấy PCM stream, bạn cần thay thế bằng react-native-audio-record hoặc expo-audio (thử nghiệm)."
echo "📝 Để gửi âm thanh thực tế, hãy tích hợp một thư viện ghi âm PCM và gọi encodePcmToOpus() rồi sendAudioOpus()."
