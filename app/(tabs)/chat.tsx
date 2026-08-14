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
