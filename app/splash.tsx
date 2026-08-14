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
