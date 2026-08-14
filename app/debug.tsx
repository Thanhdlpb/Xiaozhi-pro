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
