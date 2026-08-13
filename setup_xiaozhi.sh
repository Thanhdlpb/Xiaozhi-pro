#!/bin/bash
set -e

echo "📁 Tạo cấu trúc thư mục..."
mkdir -p lib hooks components app/\(tabs\)

echo "📄 Tạo lib/socket.ts..."
cat > lib/socket.ts << 'EOF'
import io from 'socket.io-client';

let socket: any = null;

export const getSocket = (url: string = 'http://localhost:5000') => {
  if (!socket) {
    socket = io(url, {
      transports: ['websocket'],
      autoConnect: false,
    });
  }
  return socket;
};

export const disconnectSocket = () => {
  if (socket) {
    socket.disconnect();
    socket = null;
  }
};
EOF

echo "📄 Tạo lib/audioUtils.ts..."
cat > lib/audioUtils.ts << 'EOF'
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

export function createWavFile(pcmData: Int16Array, sampleRate: number = 24000): ArrayBuffer {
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
EOF

echo "📄 Tạo hooks/useXiaoZhi.ts..."
cat > hooks/useXiaoZhi.ts << 'EOF'
import { useEffect, useState, useRef } from 'react';
import { Audio } from 'expo-av';
import { getSocket } from '@/lib/socket';
import { pcmToFloat32, createWavFile } from '@/lib/audioUtils';
import * as FileSystem from 'expo-file-system';

export const useXiaoZhi = (serverUrl: string) => {
  const [status, setStatus] = useState('Đang kết nối...');
  const [emotion, setEmotion] = useState('✨');
  const [messages, setMessages] = useState<{ role: string; content: string }[]>([]);
  const [isListening, setIsListening] = useState(false);
  const [isSpeaking, setIsSpeaking] = useState(false);
  const socketRef = useRef<any>(null);
  const soundRef = useRef<Audio.Sound | null>(null);
  const pcmQueueRef = useRef<Float32Array[]>([]);
  const isPlayingRef = useRef(false);

  useEffect(() => {
    const socket = getSocket(serverUrl);
    socketRef.current = socket;

    socket.on('connect', () => {
      setStatus('Sẵn sàng');
    });
    socket.on('disconnect', () => {
      setStatus('Mất kết nối');
    });
    socket.on('state', (data: { state: string }) => {
      setStatus(data.state);
      setIsSpeaking(data.state.includes('phát') || data.state.includes('Sẵn sàng'));
    });
    socket.on('emotion', (data: { emotion: string }) => {
      setEmotion(data.emotion);
    });
    socket.on('message', (data: { role: string; content: string }) => {
      setMessages(prev => [...prev, data]);
    });
    socket.on('audio_chunk', async (data: { data: string }) => {
      const binaryString = atob(data.data);
      const bytes = new Uint8Array(binaryString.length);
      for (let i = 0; i < binaryString.length; i++) {
        bytes[i] = binaryString.charCodeAt(i);
      }
      const pcmBuffer = bytes.buffer;
      const float32 = pcmToFloat32(pcmBuffer);
      pcmQueueRef.current.push(float32);
      if (!isPlayingRef.current) {
        await drainAudioQueue();
      }
    });
    socket.on('stop_mic', () => {
      if (isListening) stopListening();
    });

    socket.connect();

    return () => {
      socket.disconnect();
      if (soundRef.current) {
        soundRef.current.unloadAsync();
      }
    };
  }, [serverUrl]);

  const drainAudioQueue = async () => {
    isPlayingRef.current = true;
    const targetSamples = 24000 * 0.35;
    let total = 0;
    const chunks: Float32Array[] = [];
    while (pcmQueueRef.current.length > 0 && total < targetSamples) {
      const chunk = pcmQueueRef.current.shift()!;
      chunks.push(chunk);
      total += chunk.length;
    }
    if (total === 0) {
      isPlayingRef.current = false;
      return;
    }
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
    const wavBuffer = createWavFile(int16, 24000);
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
        if (pcmQueueRef.current.length > 0) {
          await drainAudioQueue();
        }
      }
    });
  };

  const startListening = () => {
    if (socketRef.current) {
      socketRef.current.emit('start_listening');
      setIsListening(true);
    }
  };

  const stopListening = () => {
    if (socketRef.current) {
      socketRef.current.emit('stop_listening');
      setIsListening(false);
    }
  };

  const sendText = (text: string) => {
    if (socketRef.current) {
      socketRef.current.emit('text_input', { text });
    }
  };

  const sendAudio = (pcmData: ArrayBuffer) => {
    if (socketRef.current && isListening) {
      socketRef.current.emit('audio_data', pcmData);
    }
  };

  return {
    status,
    emotion,
    messages,
    isListening,
    isSpeaking,
    startListening,
    stopListening,
    sendText,
    sendAudio,
  };
};
EOF

echo "📄 Tạo app/(tabs)/chat.tsx..."
cat > app/\(tabs\)/chat.tsx << 'EOF'
import React, { useState, useRef, useEffect } from 'react';
import {
  View, Text, TextInput, TouchableOpacity, ScrollView,
  StyleSheet, SafeAreaView, StatusBar, ActivityIndicator
} from 'react-native';
import { useXiaoZhi } from '@/hooks/useXiaoZhi';
import { Audio } from 'expo-av';
import { Ionicons } from '@expo/vector-icons';

export default function ChatScreen() {
  const serverUrl = 'http://localhost:5000'; // Thay đổi thành IP thực tế của server
  const { status, emotion, messages, isListening, startListening, stopListening, sendText } =
    useXiaoZhi(serverUrl);
  const [inputText, setInputText] = useState('');
  const [isRecording, setIsRecording] = useState(false);
  const scrollViewRef = useRef<ScrollView>(null);
  const recordingRef = useRef<Audio.Recording | null>(null);

  const startRecord = async () => {
    try {
      await Audio.setAudioModeAsync({
        allowsRecordingIOS: true,
        playsInSilentModeIOS: true,
      });
      const { recording } = await Audio.Recording.createAsync(
        Audio.RecordingOptionsPresets.HIGH_QUALITY
      );
      recordingRef.current = recording;
      setIsRecording(true);
      startListening();
    } catch (err) {
      console.error('Failed to start recording', err);
    }
  };

  const stopRecord = async () => {
    if (!recordingRef.current) return;
    setIsRecording(false);
    await recordingRef.current.stopAndUnloadAsync();
    const uri = recordingRef.current.getURI();
    recordingRef.current = null;
    stopListening();
    // Nếu cần gửi file âm thanh, bạn có thể đọc file và gửi qua socket
    // nhưng để đơn giản, tạm thời bỏ qua
  };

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
        <View style={styles.statusBadge}>
          <Text style={styles.statusText}>{status}</Text>
        </View>
      </View>

      <View style={styles.avatarContainer}>
        <Text style={styles.emotion}>{emotion}</Text>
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
        <TouchableOpacity
          style={[styles.micBtn, isRecording && styles.micBtnActive]}
          onPressIn={startRecord}
          onPressOut={stopRecord}
        >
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
  statusText: { color: '#10b981', fontSize: 12 },
  avatarContainer: {
    alignItems: 'center',
    paddingVertical: 16,
  },
  emotion: { fontSize: 48 },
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
EOF

echo "📄 Tạo app/settings.tsx..."
cat > app/settings.tsx << 'EOF'
import React, { useState, useEffect } from 'react';
import {
  View, Text, TextInput, TouchableOpacity, StyleSheet,
  SafeAreaView, Switch, Alert
} from 'react-native';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { useRouter } from 'expo-router';

export default function SettingsScreen() {
  const router = useRouter();
  const [otaUrl, setOtaUrl] = useState('https://api.tenclass.net/xiaozhi/ota/');
  const [activateUrl, setActivateUrl] = useState('https://api.tenclass.net/xiaozhi/ota/activate');
  const [wsOrigin, setWsOrigin] = useState('https://xiaozhi.me');
  const [userAgent, setUserAgent] = useState('XiaoZhi-PythonPro/3.2');
  const [deviceId, setDeviceId] = useState('');
  const [clientId, setClientId] = useState('');
  const [audioHeader, setAudioHeader] = useState(true);

  useEffect(() => {
    (async () => {
      const stored = await AsyncStorage.getItem('xiaozhi_config');
      if (stored) {
        try {
          const cfg = JSON.parse(stored);
          setOtaUrl(cfg.otaUrl || otaUrl);
          setActivateUrl(cfg.activateUrl || activateUrl);
          setWsOrigin(cfg.wsOrigin || wsOrigin);
          setUserAgent(cfg.userAgent || userAgent);
          setDeviceId(cfg.deviceId || '');
          setClientId(cfg.clientId || '');
          setAudioHeader(cfg.audioHeader !== undefined ? cfg.audioHeader : true);
        } catch (e) {}
      }
    })();
  }, []);

  const saveSettings = async () => {
    const config = { otaUrl, activateUrl, wsOrigin, userAgent, deviceId, clientId, audioHeader };
    await AsyncStorage.setItem('xiaozhi_config', JSON.stringify(config));
    Alert.alert('Thành công', 'Đã lưu cấu hình!');
  };

  return (
    <SafeAreaView style={styles.container}>
      <View style={styles.card}>
        <Text style={styles.title}><Text style={styles.icon}>⚙️</Text> Cài đặt</Text>
        <View style={styles.field}>
          <Text style={styles.label}>OTA URL</Text>
          <TextInput style={styles.input} value={otaUrl} onChangeText={setOtaUrl} />
        </View>
        <View style={styles.field}>
          <Text style={styles.label}>Activate URL</Text>
          <TextInput style={styles.input} value={activateUrl} onChangeText={setActivateUrl} />
        </View>
        <View style={styles.field}>
          <Text style={styles.label}>WebSocket Origin</Text>
          <TextInput style={styles.input} value={wsOrigin} onChangeText={setWsOrigin} />
        </View>
        <View style={styles.field}>
          <Text style={styles.label}>User Agent</Text>
          <TextInput style={styles.input} value={userAgent} onChangeText={setUserAgent} />
        </View>
        <View style={styles.field}>
          <Text style={styles.label}>Device ID</Text>
          <TextInput style={styles.input} value={deviceId} onChangeText={setDeviceId} />
        </View>
        <View style={styles.field}>
          <Text style={styles.label}>Client ID</Text>
          <TextInput style={styles.input} value={clientId} onChangeText={setClientId} />
        </View>
        <View style={styles.fieldRow}>
          <Text style={styles.label}>Audio Header (4 bytes)</Text>
          <Switch value={audioHeader} onValueChange={setAudioHeader} />
        </View>
        <TouchableOpacity style={styles.saveBtn} onPress={saveSettings}>
          <Text style={styles.saveBtnText}>💾 Lưu cấu hình</Text>
        </TouchableOpacity>
        <TouchableOpacity onPress={() => router.back()}>
          <Text style={styles.back}>← Quay lại chat</Text>
        </TouchableOpacity>
      </View>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#0a0b12', padding: 20, justifyContent: 'center' },
  card: {
    backgroundColor: 'rgba(18,20,28,0.8)',
    padding: 24,
    borderRadius: 24,
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.06)',
  },
  title: { fontSize: 24, fontWeight: '600', color: 'white', marginBottom: 20 },
  icon: { color: '#6366f1' },
  field: { marginBottom: 16 },
  fieldRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 },
  label: { color: '#94a3b8', marginBottom: 4, fontSize: 14 },
  input: {
    backgroundColor: 'rgba(255,255,255,0.04)',
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.08)',
    borderRadius: 12,
    padding: 10,
    color: 'white',
  },
  saveBtn: {
    backgroundColor: '#6366f1',
    padding: 14,
    borderRadius: 12,
    alignItems: 'center',
    marginTop: 8,
  },
  saveBtnText: { color: 'white', fontWeight: '600' },
  back: { color: '#94a3b8', marginTop: 16, textAlign: 'center' },
});
EOF

echo "📄 Cập nhật app/_layout.tsx (nếu chưa có stack)..."
# Kiểm tra nếu file tồn tại thì backup, nếu không thì tạo mới
if [ -f app/_layout.tsx ]; then
  cp app/_layout.tsx app/_layout.tsx.bak
fi
cat > app/_layout.tsx << 'EOF'
import { Stack } from 'expo-router';

export default function Layout() {
  return (
    <Stack>
      <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
      <Stack.Screen name="settings" options={{ presentation: 'modal', title: 'Cài đặt' }} />
    </Stack>
  );
}
EOF

echo "📄 Tạo app/(tabs)/_layout.tsx (nếu chưa có)..."
mkdir -p app/\(tabs\)
cat > app/\(tabs\)/_layout.tsx << 'EOF'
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
EOF

echo "✅ Hoàn tất! Đã tạo tất cả file."
echo "🔧 Nhớ thay đổi serverUrl trong app/(tabs)/chat.tsx thành IP thực tế của máy chạy backend."
echo "🚀 Chạy 'npx expo start' để khởi động ứng dụng."
