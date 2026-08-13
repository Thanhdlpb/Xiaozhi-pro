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
