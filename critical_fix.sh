#!/bin/bash

echo "🔥 FIX CRITICAL LỖI KHỞI ĐỘNG APP"

echo "📄 Tạo app/_layout.tsx với ErrorBoundary sớm..."
cat > app/_layout.tsx << 'LAYOUT'
import React, { useEffect, useState } from 'react';
import { View, Text, StyleSheet, TouchableOpacity } from 'react-native';
import { Stack } from 'expo-router';

// ErrorBoundary đơn giản
class SimpleErrorBoundary extends React.Component {
  state = { hasError: false, error: null };
  static getDerivedStateFromError(error) {
    return { hasError: true, error };
  }
  componentDidCatch(error, errorInfo) {
    console.error('App crashed:', error, errorInfo);
  }
  render() {
    if (this.state.hasError) {
      return (
        <View style={styles.errorContainer}>
          <Text style={styles.errorTitle}>⚠️ Ứng dụng gặp lỗi</Text>
          <Text style={styles.errorMsg}>{this.state.error?.toString()}</Text>
          <TouchableOpacity style={styles.reloadBtn} onPress={() => this.setState({ hasError: false })}>
            <Text style={styles.reloadText}>🔄 Thử lại</Text>
          </TouchableOpacity>
        </View>
      );
    }
    return this.props.children;
  }
}

const styles = StyleSheet.create({
  errorContainer: { flex: 1, justifyContent: 'center', alignItems: 'center', padding: 20, backgroundColor: '#0a0b12' },
  errorTitle: { color: '#ef4444', fontSize: 20, fontWeight: 'bold', marginBottom: 10 },
  errorMsg: { color: '#f1f5f9', textAlign: 'center', marginBottom: 20 },
  reloadBtn: { backgroundColor: '#6366f1', paddingHorizontal: 20, paddingVertical: 10, borderRadius: 8 },
  reloadText: { color: '#fff', fontWeight: '600' },
});

export default function Layout() {
  const [isReady, setIsReady] = useState(false);

  useEffect(() => {
    // Bắt lỗi toàn cục sớm
    if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
      const originalHandler = ErrorUtils.getGlobalHandler();
      ErrorUtils.setGlobalHandler((error, isFatal) => {
        console.error('🔴 GLOBAL ERROR:', error);
        originalHandler(error, isFatal);
      });
    }
    console.log('App layout mounted');
    setIsReady(true);
  }, []);

  if (!isReady) {
    return (
      <View style={{ flex: 1, backgroundColor: '#0a0b12', justifyContent: 'center', alignItems: 'center' }}>
        <Text style={{ color: '#f1f5f9', fontSize: 18 }}>Đang khởi động...</Text>
      </View>
    );
  }

  return (
    <SimpleErrorBoundary>
      <Stack>
        <Stack.Screen name="splash" options={{ headerShown: false }} />
        <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
        <Stack.Screen name="debug" options={{ presentation: 'modal', title: 'Debug Logs' }} />
      </Stack>
    </SimpleErrorBoundary>
  );
}
LAYOUT

echo "📄 Tạo app/splash.tsx..."
cat > app/splash.tsx << 'SPLASH'
import React from 'react';
import { View, Text, TouchableOpacity, StyleSheet, StatusBar } from 'react-native';
import { Link } from 'expo-router';

export default function Splash() {
  return (
    <View style={styles.container}>
      <StatusBar barStyle="light-content" />
      <Text style={styles.title}>🤖 XiaoZhi AI</Text>
      <Text style={styles.subtitle}>Phiên bản 1.0.0</Text>
      <Link href="/(tabs)/chat" asChild>
        <TouchableOpacity style={styles.mainBtn}>
          <Text style={styles.mainBtnText}>🚀 Vào Chat</Text>
        </TouchableOpacity>
      </Link>
      <Link href="/debug" asChild>
        <TouchableOpacity style={styles.debugBtn}>
          <Text style={styles.debugBtnText}>🐛 Xem Debug Log</Text>
        </TouchableOpacity>
      </Link>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: '#0a0b12',
    justifyContent: 'center',
    alignItems: 'center',
    padding: 20,
  },
  title: {
    fontSize: 32,
    fontWeight: '700',
    color: '#f1f5f9',
    marginBottom: 8,
  },
  subtitle: {
    fontSize: 16,
    color: '#94a3b8',
    marginBottom: 40,
  },
  mainBtn: {
    backgroundColor: '#6366f1',
    paddingHorizontal: 40,
    paddingVertical: 14,
    borderRadius: 12,
    marginBottom: 16,
  },
  mainBtnText: {
    color: '#fff',
    fontSize: 18,
    fontWeight: '600',
  },
  debugBtn: {
    paddingHorizontal: 24,
    paddingVertical: 10,
    borderRadius: 8,
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.1)',
  },
  debugBtnText: {
    color: '#94a3b8',
    fontSize: 14,
  },
});
SPLASH

echo "📄 Tạo lib/logger.ts đơn giản..."
cat > lib/logger.ts << 'LOGGER'
import * as FileSystem from 'expo-file-system';

const LOG_FILE = FileSystem.documentDirectory + 'app.log';

export async function logToFile(message: string, data?: any) {
  try {
    const timestamp = new Date().toISOString();
    let logEntry = `[${timestamp}] ${message}`;
    if (data) logEntry += ' ' + JSON.stringify(data, null, 2);
    logEntry += '\n';
    await FileSystem.writeAsStringAsync(LOG_FILE, logEntry, {
      encoding: FileSystem.EncodingType.UTF8,
      append: true,
    });
  } catch (e) { /* ignore */ }
}

export async function getLogs() {
  try { return await FileSystem.readAsStringAsync(LOG_FILE); } catch { return 'Chưa có log'; }
}

export async function clearLogs() {
  try { await FileSystem.writeAsStringAsync(LOG_FILE, ''); } catch { /* ignore */ }
}

export function setupGlobalErrorHandler() {
  const originalError = console.error;
  console.error = (...args) => {
    logToFile('console.error', args);
    originalError(...args);
  };
  if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
    const originalHandler = ErrorUtils.getGlobalHandler();
    ErrorUtils.setGlobalHandler((error, isFatal) => {
      logToFile('Global error', { error: error?.toString(), stack: error?.stack, isFatal });
      originalHandler(error, isFatal);
    });
  }
}
LOGGER

echo "📄 Tạo hooks/useXiaoZhi.ts (phiên bản đơn giản)..."
cat > hooks/useXiaoZhi.ts << 'HOOK'
import { useState, useEffect } from 'react';
import { logToFile } from '@/lib/logger';

export const useXiaoZhi = () => {
  const [status, setStatus] = useState('Sẵn sàng');
  const [emotion, setEmotion] = useState('✨');
  const [messages, setMessages] = useState<{ role: string; content: string }[]>([]);
  const [isMicOn, setIsMicOn] = useState(false);

  useEffect(() => {
    logToFile('useXiaoZhi mounted');
  }, []);

  const sendText = (text: string) => {
    if (text.trim()) {
      setMessages(prev => [...prev, { role: 'user', content: text }]);
      setTimeout(() => {
        setMessages(prev => [...prev, { role: 'assistant', content: 'Xin chào! Tôi là XiaoZhi AI. Chức năng đang được phát triển.' }]);
      }, 500);
    }
  };

  return {
    status,
    emotion,
    messages,
    isMicOn,
    sendText,
    startMic: () => console.log('startMic'),
    stopMic: () => console.log('stopMic'),
  };
};
HOOK

echo "📄 Tạo app/(tabs)/chat.tsx..."
mkdir -p app/\(tabs\)
cat > app/\(tabs\)/chat.tsx << 'CHAT'
import React, { useState, useRef, useEffect } from 'react';
import { View, Text, TextInput, TouchableOpacity, ScrollView, StyleSheet, SafeAreaView, StatusBar } from 'react-native';
import { useXiaoZhi } from '@/hooks/useXiaoZhi';
import { Ionicons } from '@expo/vector-icons';
import { Link } from 'expo-router';

export default function ChatScreen() {
  const { status, emotion, messages, isMicOn, sendText } = useXiaoZhi();
  const [inputText, setInputText] = useState('');
  const scrollViewRef = useRef<ScrollView>(null);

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
      </View>

      <ScrollView ref={scrollViewRef} style={styles.chatScroll} contentContainerStyle={styles.chatContent}>
        {messages.map((msg, index) => (
          <View key={index} style={[styles.msg, msg.role === 'user' ? styles.msgUser : styles.msgAssistant]}>
            <Text style={styles.msgText}>{msg.content}</Text>
          </View>
        ))}
      </ScrollView>

      <View style={styles.bottomBar}>
        <Link href="/debug" asChild>
          <TouchableOpacity style={styles.debugBtn}>
            <Ionicons name="bug" size={24} color="#94a3b8" />
          </TouchableOpacity>
        </Link>
        <TextInput
          style={styles.input}
          placeholder="Nhập tin nhắn..."
          placeholderTextColor="#64748b"
          value={inputText}
          onChangeText={setInputText}
          onSubmitEditing={() => { if (inputText.trim()) { sendText(inputText); setInputText(''); } }}
        />
        <TouchableOpacity style={[styles.micBtn, isMicOn && styles.micBtnActive]}>
          <Ionicons name="mic" size={24} color="white" />
        </TouchableOpacity>
        <TouchableOpacity style={styles.sendBtn} onPress={() => { if (inputText.trim()) { sendText(inputText); setInputText(''); } }}>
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
  avatarContainer: { alignItems: 'center', paddingVertical: 16 },
  emotion: { fontSize: 48 },
  chatScroll: { flex: 1 },
  chatContent: { paddingHorizontal: 16, paddingVertical: 12, gap: 10 },
  msg: { maxWidth: '80%', padding: 12, borderRadius: 20, marginVertical: 4 },
  msgUser: { alignSelf: 'flex-end', backgroundColor: '#6366f1', borderBottomRightRadius: 6 },
  msgAssistant: { alignSelf: 'flex-start', backgroundColor: 'rgba(30,32,44,0.7)', borderBottomLeftRadius: 6 },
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
  debugBtn: { width: 44, height: 44, alignItems: 'center', justifyContent: 'center' },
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
  micBtnActive: { backgroundColor: '#f43f5e', borderColor: '#f43f5e' },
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

echo "📄 Tạo app/debug.tsx..."
cat > app/debug.tsx << 'DEBUG'
import React, { useState, useEffect } from 'react';
import { View, Text, TouchableOpacity, StyleSheet, ScrollView, SafeAreaView, Alert } from 'react-native';
import { Link } from 'expo-router';
import { getLogs, clearLogs } from '@/lib/logger';
import * as Clipboard from 'expo-clipboard';

export default function DebugScreen() {
  const [logs, setLogs] = useState('');
  useEffect(() => {
    loadLogs();
  }, []);

  const loadLogs = async () => {
    const content = await getLogs();
    setLogs(content || 'Chưa có log');
  };

  const copyLog = async () => {
    await Clipboard.setStringAsync(logs);
    Alert.alert('Đã copy log');
  };

  const clearLog = async () => {
    await clearLogs();
    setLogs('Đã xóa log');
  };

  return (
    <SafeAreaView style={styles.container}>
      <View style={styles.header}>
        <Link href="/splash" asChild>
          <TouchableOpacity><Text style={styles.backText}>← Quay lại</Text></TouchableOpacity>
        </Link>
        <Text style={styles.title}>📋 Debug Logs</Text>
      </View>
      <View style={styles.actions}>
        <TouchableOpacity onPress={loadLogs} style={styles.btn}><Text>🔄 Refresh</Text></TouchableOpacity>
        <TouchableOpacity onPress={copyLog} style={styles.btn}><Text>📋 Copy</Text></TouchableOpacity>
        <TouchableOpacity onPress={clearLog} style={styles.btn}><Text>🗑️ Clear</Text></TouchableOpacity>
      </View>
      <ScrollView style={styles.scrollView}>
        <Text style={styles.logText}>{logs}</Text>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#0a0b12' },
  header: { flexDirection: 'row', alignItems: 'center', padding: 16, borderBottomWidth: 1, borderBottomColor: 'rgba(255,255,255,0.06)' },
  backText: { color: '#6366f1', fontSize: 16, marginRight: 16 },
  title: { color: '#f1f5f9', fontSize: 18, fontWeight: '600' },
  actions: { flexDirection: 'row', padding: 8, gap: 8, justifyContent: 'center' },
  btn: { padding: 8, backgroundColor: 'rgba(255,255,255,0.04)', borderRadius: 8, borderWidth: 1, borderColor: 'rgba(255,255,255,0.06)' },
  scrollView: { flex: 1, padding: 16 },
  logText: { color: '#cbd5e1', fontSize: 12, fontFamily: 'monospace', lineHeight: 18 },
});
DEBUG

echo "📄 Tạo app/index.tsx chuyển hướng đến splash..."
cat > app/index.tsx << 'INDEX'
import { Redirect } from 'expo-router';
export default function Index() {
  return <Redirect href="/splash" />;
}
INDEX

echo "📄 Tạo app/(tabs)/_layout.tsx..."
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

echo "✅ Tất cả các file đã được cập nhật. Hãy build lại app."
echo "📦 Build với EAS: eas build --platform android --profile preview"
