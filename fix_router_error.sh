#!/bin/bash

echo "📄 Cập nhật app/splash.tsx (bỏ useRouter)..."
cat > app/splash.tsx << 'SPLASH'
import React from 'react';
import { View, Text, TouchableOpacity, StyleSheet, StatusBar } from 'react-native';
import { Link, useRouter } from 'expo-router';

export default function Splash() {
  const router = useRouter();

  const goToChat = () => {
    router.replace('/(tabs)/chat');
  };

  const goToDebug = () => {
    router.push('/debug');
  };

  return (
    <View style={styles.container}>
      <StatusBar barStyle="light-content" />
      <Text style={styles.title}>🤖 XiaoZhi AI</Text>
      <Text style={styles.subtitle}>Phiên bản 1.0.0</Text>
      <TouchableOpacity style={styles.mainBtn} onPress={goToChat}>
        <Text style={styles.mainBtnText}>🚀 Vào Chat</Text>
      </TouchableOpacity>
      <TouchableOpacity style={styles.debugBtn} onPress={goToDebug}>
        <Text style={styles.debugBtnText}>🐛 Xem Debug Log</Text>
      </TouchableOpacity>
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

echo "📄 Cập nhật app/debug.tsx (sửa useRouter)..."
cat > app/debug.tsx << 'DEBUG'
import React, { useState, useEffect, useRef } from 'react';
import { 
  View, Text, StyleSheet, ScrollView, TouchableOpacity, 
  Share, Alert, Platform, SafeAreaView 
} from 'react-native';
import { getLogs, logToFile, clearLogs } from '@/lib/logger';
import { useRouter, Stack } from 'expo-router';
import * as Clipboard from 'expo-clipboard';

export default function DebugScreen() {
  const [logs, setLogs] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const router = useRouter();
  const scrollViewRef = useRef<ScrollView>(null);

  const loadLogs = async () => {
    setIsLoading(true);
    const content = await getLogs();
    setLogs(content || 'Chưa có log');
    setIsLoading(false);
    setTimeout(() => scrollViewRef.current?.scrollToEnd({ animated: true }), 100);
  };

  useEffect(() => {
    loadLogs();
    const interval = setInterval(loadLogs, 5000);
    return () => clearInterval(interval);
  }, []);

  const handleCopy = async () => {
    await Clipboard.setStringAsync(logs);
    Alert.alert('✅ Đã copy log vào clipboard');
  };

  const handleShare = async () => {
    try {
      await Share.share({
        message: logs,
        title: 'App Logs',
      });
    } catch (e) {
      Alert.alert('Lỗi', 'Không thể chia sẻ log');
    }
  };

  const handleClear = async () => {
    Alert.alert('Xác nhận', 'Xóa toàn bộ log?', [
      { text: 'Hủy', style: 'cancel' },
      { 
        text: 'Xóa', 
        style: 'destructive',
        onPress: async () => {
          await clearLogs();
          setLogs('Đã xóa log');
        }
      }
    ]);
  };

  const handleAddTestLog = () => {
    logToFile('Test log from debug screen');
    loadLogs();
  };

  return (
    <SafeAreaView style={styles.container}>
      <View style={styles.header}>
        <TouchableOpacity onPress={() => router.back()} style={styles.backBtn}>
          <Text style={styles.backText}>← Quay lại</Text>
        </TouchableOpacity>
        <Text style={styles.title}>📋 Debug Logs</Text>
      </View>
      
      <View style={styles.actions}>
        <TouchableOpacity onPress={loadLogs} style={styles.actionBtn}>
          <Text style={styles.actionText}>🔄 Refresh</Text>
        </TouchableOpacity>
        <TouchableOpacity onPress={handleCopy} style={[styles.actionBtn, styles.copyBtn]}>
          <Text style={styles.actionText}>📋 Copy</Text>
        </TouchableOpacity>
        <TouchableOpacity onPress={handleShare} style={styles.actionBtn}>
          <Text style={styles.actionText}>📤 Share</Text>
        </TouchableOpacity>
        <TouchableOpacity onPress={handleClear} style={[styles.actionBtn, styles.clearBtn]}>
          <Text style={styles.actionText}>🗑️ Clear</Text>
        </TouchableOpacity>
      </View>

      <View style={styles.logContainer}>
        <ScrollView 
          ref={scrollViewRef}
          style={styles.scrollView}
          contentContainerStyle={styles.scrollContent}
        >
          {isLoading ? (
            <Text style={styles.logText}>Đang tải...</Text>
          ) : logs ? (
            <Text style={styles.logText} selectable={true}>
              {logs}
            </Text>
          ) : (
            <Text style={styles.logText}>Chưa có log</Text>
          )}
        </ScrollView>
      </View>

      <View style={styles.footer}>
        <TouchableOpacity onPress={handleAddTestLog} style={styles.testBtn}>
          <Text style={styles.testBtnText}>➕ Thêm test log</Text>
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
    padding: 16,
    borderBottomWidth: 1,
    borderBottomColor: 'rgba(255,255,255,0.06)',
  },
  backBtn: { marginRight: 16 },
  backText: { color: '#6366f1', fontSize: 16 },
  title: { color: '#f1f5f9', fontSize: 18, fontWeight: '600' },
  actions: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    padding: 8,
    gap: 6,
    justifyContent: 'center',
  },
  actionBtn: {
    paddingHorizontal: 12,
    paddingVertical: 6,
    backgroundColor: 'rgba(255,255,255,0.04)',
    borderRadius: 8,
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.06)',
    marginHorizontal: 2,
  },
  copyBtn: { borderColor: 'rgba(99,102,241,0.3)' },
  clearBtn: { borderColor: 'rgba(244,63,94,0.3)' },
  actionText: { color: '#94a3b8', fontSize: 13 },
  logContainer: { flex: 1, marginHorizontal: 12 },
  scrollView: { flex: 1, backgroundColor: 'rgba(0,0,0,0.3)', borderRadius: 8, padding: 8 },
  scrollContent: { paddingBottom: 20 },
  logText: { 
    color: '#cbd5e1', 
    fontSize: 12, 
    fontFamily: Platform.OS === 'ios' ? 'Menlo' : 'monospace',
    lineHeight: 18,
  },
  footer: {
    padding: 12,
    alignItems: 'center',
    borderTopWidth: 1,
    borderTopColor: 'rgba(255,255,255,0.06)',
  },
  testBtn: {
    paddingHorizontal: 20,
    paddingVertical: 8,
    backgroundColor: 'rgba(99,102,241,0.12)',
    borderRadius: 8,
    borderWidth: 1,
    borderColor: 'rgba(99,102,241,0.2)',
  },
  testBtnText: { color: '#6366f1', fontSize: 14 },
});
DEBUG

echo "📄 Cập nhật app/(tabs)/chat.tsx (sửa useRouter)..."
# Backup file cũ
cp app/\(tabs\)/chat.tsx app/\(tabs\)/chat.tsx.bak 2>/dev/null || echo "ℹ️  Không có file chat cũ"

# Tạo lại chat.tsx
cat > app/\(tabs\)/chat.tsx << 'CHAT'
import React, { useState, useRef, useEffect } from 'react';
import {
  View, Text, TextInput, TouchableOpacity, ScrollView,
  StyleSheet, SafeAreaView, StatusBar, ActivityIndicator
} from 'react-native';
import { useXiaoZhi } from '@/hooks/useXiaoZhi';
import { Ionicons } from '@expo/vector-icons';
import { useRouter } from 'expo-router';

export default function ChatScreen() {
  const { status, emotion, messages, isMicOn, sendText } = useXiaoZhi();
  const [inputText, setInputText] = useState('');
  const scrollViewRef = useRef<ScrollView>(null);
  const router = useRouter();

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
        <TouchableOpacity style={styles.debugBtn} onPress={() => router.push('/debug')}>
          <Ionicons name="bug" size={24} color="#94a3b8" />
        </TouchableOpacity>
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

echo "📄 Cập nhật app/_layout.tsx (đã có sẵn, kiểm tra)..."
cat > app/_layout.tsx << 'LAYOUT'
import { Stack } from 'expo-router';
import { useEffect } from 'react';
import ErrorBoundary from '@/components/ErrorBoundary';
import { setupGlobalErrorHandler, logToFile } from '@/lib/logger';
import { ThemeProvider } from '@/lib/theme-provider';

export default function Layout() {
  useEffect(() => {
    setupGlobalErrorHandler();
    logToFile('App started');
  }, []);

  return (
    <ThemeProvider>
      <ErrorBoundary>
        <Stack>
          <Stack.Screen name="splash" options={{ headerShown: false }} />
          <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
          <Stack.Screen name="debug" options={{ presentation: 'modal', title: 'Debug Logs' }} />
        </Stack>
      </ErrorBoundary>
    </ThemeProvider>
  );
}
LAYOUT

echo "📄 Đảm bảo app/index.tsx chuyển hướng đến splash..."
cat > app/index.tsx << 'INDEX'
import { Redirect } from 'expo-router';
export default function Index() {
  return <Redirect href="/splash" />;
}
INDEX

echo "📄 Cập nhật app/(tabs)/_layout.tsx..."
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

echo "✅ Đã sửa lỗi useRouter và khôi phục giao diện."
echo "🔧 Build lại app và kiểm tra."
