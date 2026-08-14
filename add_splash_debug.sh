#!/bin/bash

echo "📄 Tạo app/splash.tsx ..."
cat > app/splash.tsx << 'SPLASH'
import React, { useEffect } from 'react';
import { View, Text, TouchableOpacity, StyleSheet, StatusBar } from 'react-native';
import { useRouter } from 'expo-router';
import * as SplashScreen from 'expo-splash-screen';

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

echo "📄 Cập nhật app/_layout.tsx để splash làm màn hình chính..."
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

echo "📄 Cập nhật app/index.tsx (nếu có) để chuyển hướng đến splash..."
# Nếu chưa có index.tsx, tạo mới
if [ ! -f app/index.tsx ]; then
  cat > app/index.tsx << 'INDEX'
import { Redirect } from 'expo-router';
export default function Index() {
  return <Redirect href="/splash" />;
}
INDEX
else
  sed -i 's/export default function Index()/import { Redirect } from "expo-router";\nexport default function Index() { return <Redirect href="\/splash" \/>; }/g' app/index.tsx 2>/dev/null || echo "ℹ️  Không thể cập nhật index.tsx, bạn có thể tự tạo với nội dung: <Redirect href='/splash' />"
fi

echo "✅ Đã thêm Splash Screen với nút Debug."
echo "🔧 Build lại app và kiểm tra."
