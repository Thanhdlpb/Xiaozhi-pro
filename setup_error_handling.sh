#!/bin/bash
set -e

echo "📁 Tạo thư mục lib (nếu chưa có)..."
mkdir -p lib components

echo "📄 Tạo lib/logger.ts ..."
cat > lib/logger.ts << 'LOGGER'
import * as FileSystem from 'expo-file-system';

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
    return '';
  }
}

// Global error handler
export function setupGlobalErrorHandler() {
  // Bắt lỗi JS runtime
  const originalError = console.error;
  console.error = (...args) => {
    logToFile('console.error', args);
    originalError(...args);
  };

  // Bắt lỗi promise unhandled
  if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
    const originalHandler = ErrorUtils.getGlobalHandler();
    ErrorUtils.setGlobalHandler((error, isFatal) => {
      logToFile('Global error', { error: error?.toString(), isFatal });
      originalHandler(error, isFatal);
    });
  }
}
LOGGER

echo "📄 Tạo components/ErrorBoundary.tsx ..."
cat > components/ErrorBoundary.tsx << 'BOUNDARY'
import React, { Component, ReactNode } from 'react';
import { View, Text, StyleSheet, TouchableOpacity, ScrollView } from 'react-native';
import { logToFile } from '@/lib/logger';

interface Props {
  children: ReactNode;
  fallback?: ReactNode;
}

interface State {
  hasError: boolean;
  error?: Error;
}

export default class ErrorBoundary extends Component<Props, State> {
  constructor(props: Props) {
    super(props);
    this.state = { hasError: false };
  }

  static getDerivedStateFromError(error: Error): State {
    return { hasError: true, error };
  }

  componentDidCatch(error: Error, errorInfo: any) {
    logToFile('ErrorBoundary caught', { error: error.toString(), stack: error.stack, errorInfo });
  }

  render() {
    if (this.state.hasError) {
      if (this.props.fallback) {
        return this.props.fallback;
      }
      return (
        <View style={styles.container}>
          <Text style={styles.title}>⚠️ Có lỗi xảy ra</Text>
          <ScrollView style={styles.scrollView}>
            <Text style={styles.error}>{this.state.error?.toString()}</Text>
          </ScrollView>
          <TouchableOpacity
            style={styles.button}
            onPress={() => this.setState({ hasError: false })}
          >
            <Text style={styles.buttonText}>Thử lại</Text>
          </TouchableOpacity>
        </View>
      );
    }
    return this.props.children;
  }
}

const styles = StyleSheet.create({
  container: { flex: 1, justifyContent: 'center', alignItems: 'center', padding: 20, backgroundColor: '#0a0b12' },
  title: { fontSize: 20, fontWeight: 'bold', color: '#f1f5f9', marginBottom: 10 },
  scrollView: { maxHeight: 200, width: '100%', marginBottom: 20 },
  error: { color: '#ef4444', textAlign: 'center' },
  button: { backgroundColor: '#6366f1', paddingHorizontal: 20, paddingVertical: 10, borderRadius: 8 },
  buttonText: { color: '#fff', fontWeight: '600' },
});
BOUNDARY

echo "📄 Cập nhật app/_layout.tsx ..."
cat > app/_layout.tsx << 'LAYOUT'
import { Stack } from 'expo-router';
import { useEffect } from 'react';
import ErrorBoundary from '@/components/ErrorBoundary';
import { setupGlobalErrorHandler, logToFile } from '@/lib/logger';

export default function Layout() {
  useEffect(() => {
    setupGlobalErrorHandler();
    logToFile('App started');
  }, []);

  return (
    <ErrorBoundary>
      <Stack>
        <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
      </Stack>
    </ErrorBoundary>
  );
}
LAYOUT

echo "📄 Cập nhật app/(tabs)/chat.tsx để bọc thêm ErrorBoundary (tùy chọn)..."
# (Không cần thiết vì _layout đã bọc toàn bộ)

echo "✅ Hoàn tất! Đã thêm cơ chế bắt lỗi."
echo "🔧 Lỗi sẽ được ghi vào file app.log trong thư mục document."
echo "📱 Build lại app và chạy. Nếu crash, hãy kiểm tra log bằng adb logcat hoặc export file log."
