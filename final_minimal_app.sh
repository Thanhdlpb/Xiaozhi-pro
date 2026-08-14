#!/bin/bash
echo "📦 Tạo các file tối giản cho app..."

mkdir -p lib hooks components app/\(tabs\)

cat > lib/logger.ts << 'LOGGER'
import * as FileSystem from 'expo-file-system';
const LOG_FILE = FileSystem.documentDirectory + 'app.log';
export async function logToFile(msg: string, data?: any) {
  try {
    const entry = `[${new Date().toISOString()}] ${msg} ${data ? JSON.stringify(data) : ''}\n`;
    await FileSystem.writeAsStringAsync(LOG_FILE, entry, { encoding: FileSystem.EncodingType.UTF8, append: true });
  } catch {}
}
export async function getLogs() {
  try { return await FileSystem.readAsStringAsync(LOG_FILE); } catch { return 'No logs'; }
}
export async function clearLogs() {
  try { await FileSystem.writeAsStringAsync(LOG_FILE, ''); } catch {}
}
LOGGER

cat > hooks/useXiaoZhi.ts << 'HOOK'
import { useState } from 'react';
export const useXiaoZhi = () => {
  const [status, setStatus] = useState('Sẵn sàng');
  const [emotion, setEmotion] = useState('✨');
  const [messages, setMessages] = useState<{role:string,content:string}[]>([]);
  const [isMicOn, setIsMicOn] = useState(false);
  const sendText = (text: string) => {
    if (!text.trim()) return;
    setMessages(prev => [...prev, { role: 'user', content: text }]);
    setTimeout(() => {
      setMessages(prev => [...prev, { role: 'assistant', content: 'Xin chào! Tôi là XiaoZhi AI.' }]);
    }, 300);
  };
  return { status, emotion, messages, isMicOn, sendText };
};
HOOK

cat > app/_layout.tsx << 'LAYOUT'
import { Stack } from 'expo-router';
import React, { useEffect, useState } from 'react';
import { View, Text, ActivityIndicator } from 'react-native';
export default function Layout() {
  const [ready, setReady] = useState(false);
  useEffect(() => { setReady(true); }, []);
  if (!ready) return <View style={{flex:1, justifyContent:'center', alignItems:'center', backgroundColor:'#0a0b12'}}><ActivityIndicator size="large" color="#6366f1" /><Text style={{color:'#fff'}}>Loading...</Text></View>;
  return <Stack><Stack.Screen name="splash" options={{headerShown:false}} /><Stack.Screen name="(tabs)" options={{headerShown:false}} /><Stack.Screen name="debug" options={{presentation:'modal', title:'Debug'}} /></Stack>;
}
LAYOUT

cat > app/splash.tsx << 'SPLASH'
import { Link } from 'expo-router';
import { View, Text, TouchableOpacity, StyleSheet } from 'react-native';
export default function Splash() {
  return <View style={styles.container}>
    <Text style={styles.title}>🤖 XiaoZhi AI</Text>
    <Link href="/(tabs)/chat" asChild><TouchableOpacity style={styles.btn}><Text style={styles.btnText}>🚀 Vào Chat</Text></TouchableOpacity></Link>
    <Link href="/debug" asChild><TouchableOpacity style={[styles.btn, {marginTop:10}]}><Text style={styles.btnText}>🐛 Debug Log</Text></TouchableOpacity></Link>
  </View>;
}
const styles = StyleSheet.create({
  container: { flex:1, backgroundColor:'#0a0b12', justifyContent:'center', alignItems:'center', padding:20 },
  title: { fontSize:32, fontWeight:'700', color:'#f1f5f9', marginBottom:30 },
  btn: { backgroundColor:'#6366f1', paddingHorizontal:30, paddingVertical:12, borderRadius:10 },
  btnText: { color:'#fff', fontSize:18, fontWeight:'600' },
});
SPLASH

cat > app/\(tabs\)/chat.tsx << 'CHAT'
import React, { useState, useRef, useEffect } from 'react';
import { View, Text, TextInput, TouchableOpacity, ScrollView, StyleSheet, SafeAreaView } from 'react-native';
import { useXiaoZhi } from '@/hooks/useXiaoZhi';
import { Ionicons } from '@expo/vector-icons';
import { Link } from 'expo-router';

export default function Chat() {
  const { status, emotion, messages, sendText } = useXiaoZhi();
  const [input, setInput] = useState('');
  const ref = useRef<ScrollView>(null);
  useEffect(() => ref.current?.scrollToEnd({ animated: true }), [messages]);
  return (
    <SafeAreaView style={styles.container}>
      <View style={styles.header}><Text style={styles.brand}>XiaoZhi AI</Text><View style={styles.status}><Text style={styles.statusText}>{status}</Text></View></View>
      <View style={styles.avatar}><Text style={styles.emotion}>{emotion}</Text></View>
      <ScrollView ref={ref} style={styles.scroll} contentContainerStyle={styles.content}>
        {messages.map((m, i) => <View key={i} style={[styles.msg, m.role==='user'?styles.user:styles.assistant]}><Text style={styles.msgText}>{m.content}</Text></View>)}
      </ScrollView>
      <View style={styles.bottom}>
        <Link href="/debug" asChild><TouchableOpacity style={styles.debugBtn}><Ionicons name="bug" size={24} color="#94a3b8" /></TouchableOpacity></Link>
        <TextInput style={styles.input} value={input} onChangeText={setInput} placeholder="Nhập..." placeholderTextColor="#64748b" onSubmitEditing={() => { if(input.trim()){ sendText(input); setInput(''); } }} />
        <TouchableOpacity style={styles.sendBtn} onPress={() => { if(input.trim()){ sendText(input); setInput(''); } }}><Ionicons name="send" size={24} color="#6366f1" /></TouchableOpacity>
      </View>
    </SafeAreaView>
  );
}
const styles = StyleSheet.create({
  container:{flex:1, backgroundColor:'#0a0b12'},
  header:{flexDirection:'row', justifyContent:'space-between', padding:16, borderBottomWidth:1, borderBottomColor:'rgba(255,255,255,0.06)'},
  brand:{fontSize:20, fontWeight:'700', color:'#f1f5f9'},
  status:{backgroundColor:'rgba(16,185,129,0.12)', paddingHorizontal:12, paddingVertical:4, borderRadius:20, borderWidth:1, borderColor:'rgba(16,185,129,0.2)'},
  statusText:{color:'#10b981', fontSize:12},
  avatar:{alignItems:'center', paddingVertical:16},
  emotion:{fontSize:48},
  scroll:{flex:1},
  content:{padding:16, gap:10},
  msg:{maxWidth:'80%', padding:12, borderRadius:20, marginVertical:4},
  user:{alignSelf:'flex-end', backgroundColor:'#6366f1', borderBottomRightRadius:6},
  assistant:{alignSelf:'flex-start', backgroundColor:'rgba(30,32,44,0.7)', borderBottomLeftRadius:6},
  msgText:{color:'#fff', fontSize:15},
  bottom:{flexDirection:'row', alignItems:'center', padding:8, borderTopWidth:1, borderTopColor:'rgba(255,255,255,0.06)', gap:8},
  debugBtn:{padding:10},
  input:{flex:1, backgroundColor:'rgba(255,255,255,0.04)', borderRadius:30, paddingHorizontal:16, paddingVertical:8, color:'#fff', borderWidth:1, borderColor:'rgba(255,255,255,0.08)'},
  sendBtn:{padding:10},
});
CHAT

cat > app/debug.tsx << 'DEBUG'
import React, { useState, useEffect } from 'react';
import { View, Text, TouchableOpacity, ScrollView, SafeAreaView, Alert } from 'react-native';
import { Link } from 'expo-router';
import { getLogs, clearLogs } from '@/lib/logger';
import * as Clipboard from 'expo-clipboard';

export default function Debug() {
  const [logs, setLogs] = useState('');
  useEffect(() => { loadLogs(); }, []);
  const loadLogs = async () => setLogs(await getLogs());
  const copyLog = async () => { await Clipboard.setStringAsync(logs); Alert.alert('Copied'); };
  const clearLog = async () => { await clearLogs(); setLogs('Cleared'); };
  return (
    <SafeAreaView style={{flex:1, backgroundColor:'#0a0b12'}}>
      <View style={{flexDirection:'row', alignItems:'center', padding:16, borderBottomWidth:1, borderBottomColor:'rgba(255,255,255,0.06)'}}>
        <Link href="/splash" asChild><TouchableOpacity><Text style={{color:'#6366f1', fontSize:16, marginRight:16}}>← Back</Text></TouchableOpacity></Link>
        <Text style={{color:'#fff', fontSize:18, fontWeight:'600'}}>📋 Debug Logs</Text>
      </View>
      <View style={{flexDirection:'row', padding:8, gap:8, justifyContent:'center'}}>
        <TouchableOpacity onPress={loadLogs} style={{padding:8, backgroundColor:'rgba(255,255,255,0.04)', borderRadius:8, borderWidth:1, borderColor:'rgba(255,255,255,0.06)'}}><Text style={{color:'#94a3b8'}}>Refresh</Text></TouchableOpacity>
        <TouchableOpacity onPress={copyLog} style={{padding:8, backgroundColor:'rgba(255,255,255,0.04)', borderRadius:8, borderWidth:1, borderColor:'rgba(255,255,255,0.06)'}}><Text style={{color:'#94a3b8'}}>Copy</Text></TouchableOpacity>
        <TouchableOpacity onPress={clearLog} style={{padding:8, backgroundColor:'rgba(255,255,255,0.04)', borderRadius:8, borderWidth:1, borderColor:'rgba(255,255,255,0.06)'}}><Text style={{color:'#94a3b8'}}>Clear</Text></TouchableOpacity>
      </View>
      <ScrollView style={{flex:1, padding:16}}><Text style={{color:'#cbd5e1', fontSize:12, fontFamily:'monospace'}}>{logs}</Text></ScrollView>
    </SafeAreaView>
  );
}
DEBUG

cat > app/index.tsx << 'INDEX'
import { Redirect } from 'expo-router';
export default function Index() { return <Redirect href="/splash" />; }
INDEX

cat > app/\(tabs\)/_layout.tsx << 'TABS'
import { Tabs } from 'expo-router';
import { Ionicons } from '@expo/vector-icons';
export default function TabsLayout() {
  return <Tabs screenOptions={{ tabBarActiveTintColor: '#6366f1', tabBarStyle: { backgroundColor: '#0a0b12', borderTopColor: 'rgba(255,255,255,0.06)' }, headerShown: false }}>
    <Tabs.Screen name="chat" options={{ title: 'Chat', tabBarIcon: ({ color }) => <Ionicons name="chatbubbles" size={24} color={color} /> }} />
  </Tabs>;
}
TABS

echo "✅ App tối giản đã sẵn sàng."
