import { Stack } from 'expo-router';
import React, { useEffect, useState } from 'react';
import { View, Text, ActivityIndicator } from 'react-native';
export default function Layout() {
  const [ready, setReady] = useState(false);
  useEffect(() => { setReady(true); }, []);
  if (!ready) return <View style={{flex:1, justifyContent:'center', alignItems:'center', backgroundColor:'#0a0b12'}}><ActivityIndicator size="large" color="#6366f1" /><Text style={{color:'#fff'}}>Loading...</Text></View>;
  return <Stack><Stack.Screen name="splash" options={{headerShown:false}} /><Stack.Screen name="(tabs)" options={{headerShown:false}} /><Stack.Screen name="debug" options={{presentation:'modal', title:'Debug'}} /></Stack>;
}
