import React, { useEffect, useState } from 'react';
import { View, Text, StyleSheet, TouchableOpacity, ScrollView, SafeAreaView, ActivityIndicator } from 'react-native';

// Bắt lỗi toàn cục ngay khi file được load
if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
  const originalHandler = ErrorUtils.getGlobalHandler();
  ErrorUtils.setGlobalHandler((error, isFatal) => {
    console.error('🔴 GLOBAL ERROR:', error);
    // Lưu vào biến toàn cục
    if (!global.__errors) global.__errors = [];
    global.__errors.push({
      error: error?.toString() || 'Unknown error',
      stack: error?.stack || '',
      isFatal,
      time: new Date().toISOString()
    });
    originalHandler(error, isFatal);
  });
}

// Bắt lỗi promise
if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
  // Đã có ở trên
}

export default function App() {
  const [errors, setErrors] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    // Load errors từ global
    if (global.__errors) setErrors(global.__errors);
    setLoading(false);
  }, []);

  const clearErrors = () => {
    global.__errors = [];
    setErrors([]);
  };

  const triggerError = () => {
    throw new Error('Lỗi thử nghiệm từ nút bấm!');
  };

  if (loading) {
    return (
      <View style={{flex:1, backgroundColor:'#0a0b12', justifyContent:'center', alignItems:'center'}}>
        <ActivityIndicator size="large" color="#6366f1" />
        <Text style={{color:'#fff', marginTop:10}}>Đang khởi động...</Text>
      </View>
    );
  }

  return (
    <SafeAreaView style={styles.container}>
      <View style={styles.header}>
        <Text style={styles.title}>🛠️ XiaoZhi Debug Console</Text>
      </View>
      <ScrollView style={styles.scroll}>
        {errors.length === 0 ? (
          <Text style={styles.success}>✅ Chưa có lỗi nào được ghi nhận. App đã sẵn sàng!</Text>
        ) : (
          errors.map((e, i) => (
            <View key={i} style={styles.errorBox}>
              <Text style={styles.errorTime}>⏱️ {e.time}</Text>
              <Text style={styles.errorText}>❌ {e.error}</Text>
              {e.stack ? <Text style={styles.errorStack}>📚 {e.stack}</Text> : null}
            </View>
          ))
        )}
        <View style={styles.buttonRow}>
          <TouchableOpacity style={styles.testBtn} onPress={triggerError}>
            <Text style={styles.btnText}>🧪 Gây lỗi</Text>
          </TouchableOpacity>
          <TouchableOpacity style={[styles.testBtn, {backgroundColor:'#ef4444'}]} onPress={clearErrors}>
            <Text style={styles.btnText}>🗑️ Xóa lỗi</Text>
          </TouchableOpacity>
        </View>
        <View style={{marginTop:20, padding:10, backgroundColor:'rgba(255,255,255,0.05)', borderRadius:8}}>
          <Text style={{color:'#94a3b8', fontSize:12}}>💡 Nếu app crash trước khi hiển thị màn hình này, lỗi nằm ở tầng native (thiếu module, permission, v.v.). Hãy kiểm tra log bằng adb logcat.</Text>
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: { flex: 1, backgroundColor: '#0a0b12' },
  header: { padding: 20, borderBottomWidth: 1, borderBottomColor: 'rgba(255,255,255,0.1)' },
  title: { color: '#f1f5f9', fontSize: 24, fontWeight: '700' },
  scroll: { flex: 1, padding: 16 },
  success: { color: '#10b981', fontSize: 18, textAlign: 'center', marginTop: 20 },
  errorBox: { backgroundColor: 'rgba(239,68,68,0.15)', padding: 12, borderRadius: 8, marginBottom: 12, borderWidth: 1, borderColor: 'rgba(239,68,68,0.3)' },
  errorTime: { color: '#94a3b8', fontSize: 12, marginBottom: 4 },
  errorText: { color: '#ef4444', fontSize: 14, fontWeight: '600' },
  errorStack: { color: '#cbd5e1', fontSize: 12, marginTop: 4, fontFamily: 'monospace' },
  buttonRow: { flexDirection: 'row', justifyContent: 'space-around', marginTop: 20 },
  testBtn: { backgroundColor: '#6366f1', paddingVertical: 12, paddingHorizontal: 20, borderRadius: 8, minWidth: 100, alignItems: 'center' },
  btnText: { color: '#fff', fontWeight: '600' },
});
