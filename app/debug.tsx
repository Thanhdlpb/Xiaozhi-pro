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
