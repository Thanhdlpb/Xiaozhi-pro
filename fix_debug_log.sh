#!/bin/bash

echo "📄 Cập nhật lib/logger.ts để log chi tiết hơn..."
cat > lib/logger.ts << 'LOGGER'
import * as FileSystem from 'expo-file-system';
import { Platform } from 'react-native';

const LOG_FILE = FileSystem.documentDirectory + 'app.log';

export async function logToFile(message: string, data?: any) {
  try {
    const timestamp = new Date().toISOString();
    let logEntry = `[${timestamp}] ${message}`;
    if (data) {
      logEntry += ' ' + JSON.stringify(data, null, 2);
    }
    logEntry += '\n';
    await FileSystem.writeAsStringAsync(LOG_FILE, logEntry, {
      encoding: FileSystem.EncodingType.UTF8,
      append: true,
    });
  } catch (e) {
    console.warn('Failed to write log:', e);
  }
}

export async function getLogs() {
  try {
    return await FileSystem.readAsStringAsync(LOG_FILE);
  } catch (e) {
    return 'Chưa có log';
  }
}

export async function clearLogs() {
  try {
    await FileSystem.writeAsStringAsync(LOG_FILE, '');
  } catch (e) {}
}

// Global error handler
export function setupGlobalErrorHandler() {
  const originalError = console.error;
  console.error = (...args) => {
    logToFile('console.error', args);
    originalError(...args);
  };

  // Bắt lỗi promise unhandled
  if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
    const originalHandler = ErrorUtils.getGlobalHandler();
    ErrorUtils.setGlobalHandler((error, isFatal) => {
      logToFile('Global error', { 
        error: error?.toString(), 
        stack: error?.stack,
        isFatal,
        platform: Platform.OS 
      });
      originalHandler(error, isFatal);
    });
  }

  // Bắt lỗi không catch
  if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
    // Đã có ở trên
  }

  // Bắt lỗi React
  const originalRender = console.error;
  console.error = (error, ...args) => {
    if (typeof error === 'string' && error.includes('React')) {
      logToFile('React error', { error, args });
    }
    originalRender(error, ...args);
  };
}

// Hàm để test log
export function testLog() {
  logToFile('Test log at ' + new Date().toISOString());
}
LOGGER

echo "📄 Cập nhật app/debug.tsx với khung copy log..."
cat > app/debug.tsx << 'DEBUG'
import React, { useState, useEffect, useRef } from 'react';
import { 
  View, Text, StyleSheet, ScrollView, TouchableOpacity, 
  Share, Alert, TextInput, Platform, SafeAreaView 
} from 'react-native';
import { getLogs, logToFile, clearLogs } from '@/lib/logger';
import { useRouter } from 'expo-router';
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
    // Cuộn xuống cuối
    setTimeout(() => scrollViewRef.current?.scrollToEnd({ animated: true }), 100);
  };

  useEffect(() => {
    loadLogs();
    // Tự động refresh mỗi 5 giây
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

echo "📄 Thêm expo-clipboard nếu chưa có..."
npm install expo-clipboard 2>/dev/null || echo "ℹ️  expo-clipboard đã có"

echo "📄 Cập nhật app/_layout.tsx đảm bảo ThemeProvider..."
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
          <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
          <Stack.Screen name="debug" options={{ presentation: 'modal', title: 'Debug Logs' }} />
        </Stack>
      </ErrorBoundary>
    </ThemeProvider>
  );
}
LAYOUT

echo "✅ Hoàn tất! Đã cập nhật màn hình Debug với nút Copy và tự động refresh."
echo "🔧 Build lại app và mở màn hình Debug. Nhấn 'Copy' để lấy log và gửi cho tôi."
