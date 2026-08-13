#!/bin/bash

echo "📄 Tạo app/debug.tsx ..."
cat > app/debug.tsx << 'DEBUG'
import React, { useState, useEffect } from 'react';
import { View, Text, StyleSheet, ScrollView, TouchableOpacity, Share, Alert } from 'react-native';
import { getLogs, logToFile } from '@/lib/logger';
import { useRouter } from 'expo-router';

export default function DebugScreen() {
  const [logs, setLogs] = useState('');
  const router = useRouter();

  const loadLogs = async () => {
    const content = await getLogs();
    setLogs(content || 'Chưa có log');
  };

  useEffect(() => {
    loadLogs();
  }, []);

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
    await logToFile('===== Log cleared =====');
    setLogs('Đã xóa log');
  };

  return (
    <View style={styles.container}>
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
        <TouchableOpacity onPress={handleShare} style={styles.actionBtn}>
          <Text style={styles.actionText}>📤 Share</Text>
        </TouchableOpacity>
        <TouchableOpacity onPress={handleClear} style={[styles.actionBtn, styles.clearBtn]}>
          <Text style={styles.actionText}>🗑️ Clear</Text>
        </TouchableOpacity>
      </View>
      <ScrollView style={styles.scrollView} contentContainerStyle={styles.scrollContent}>
        <Text style={styles.logText}>{logs}</Text>
      </ScrollView>
    </View>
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
    padding: 8,
    gap: 8,
    justifyContent: 'space-around',
  },
  actionBtn: {
    paddingHorizontal: 16,
    paddingVertical: 8,
    backgroundColor: 'rgba(255,255,255,0.04)',
    borderRadius: 8,
    borderWidth: 1,
    borderColor: 'rgba(255,255,255,0.06)',
  },
  clearBtn: { borderColor: 'rgba(244,63,94,0.3)' },
  actionText: { color: '#94a3b8', fontSize: 14 },
  scrollView: { flex: 1 },
  scrollContent: { padding: 16, paddingBottom: 40 },
  logText: { color: '#cbd5e1', fontSize: 12, fontFamily: 'monospace', lineHeight: 16 },
});
DEBUG

echo "📄 Cập nhật app/_layout.tsx để thêm route debug..."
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
        <Stack.Screen name="debug" options={{ presentation: 'modal', title: 'Debug Logs' }} />
      </Stack>
    </ErrorBoundary>
  );
}
LAYOUT

echo "📄 Thêm nút Debug vào chat.tsx..."
# Backup file cũ
cp app/\(tabs\)/chat.tsx app/\(tabs\)/chat.tsx.bak

# Thêm import useRouter
sed -i "s/import { useXiaoZhi } from '@/hooks/useXiaoZhi';/import { useXiaoZhi } from '@/hooks/useXiaoZhi';\nimport { useRouter } from 'expo-router';/" app/\(tabs\)/chat.tsx

# Thêm router = useRouter()
sed -i '/const { status, emotion, messages, isMicOn, sendText } = useXiaoZhi();/a\  const router = useRouter();' app/\(tabs\)/chat.tsx

# Thêm nút Debug vào bottom bar
sed -i '/<View style={styles.bottomBar}>/a\        <TouchableOpacity style={styles.debugBtn} onPress={() => router.push("/debug")}>\n          <Ionicons name="bug" size={24} color="#94a3b8" />\n        </TouchableOpacity>' app/\(tabs\)/chat.tsx

# Thêm style debugBtn
sed -i '/sendBtn: {/i\  debugBtn: {\n    width: 44,\n    height: 44,\n    borderRadius: 22,\n    alignItems: "center",\n    justifyContent: "center",\n  },' app/\(tabs\)/chat.tsx

echo "✅ Đã thêm màn hình Debug. Chạy app và nhấn nút 🐛 (bug) ở góc dưới để xem log."
