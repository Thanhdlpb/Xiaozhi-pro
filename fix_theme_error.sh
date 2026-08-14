#!/bin/bash

echo "🔍 Kiểm tra ThemeProvider..."
if [ ! -f lib/theme-provider.tsx ] && [ ! -f lib/theme-provider.js ]; then
  echo "📄 Tạo ThemeProvider tạm..."
  cat > lib/theme-provider.tsx << 'TP'
import React from 'react';
import { View, useColorScheme } from 'react-native';

const ThemeContext = React.createContext({ theme: 'dark', setTheme: () => {} });

export const ThemeProvider = ({ children }: { children: React.ReactNode }) => {
  const colorScheme = useColorScheme();
  const [theme, setTheme] = React.useState(colorScheme || 'dark');
  return (
    <ThemeContext.Provider value={{ theme, setTheme }}>
      <View style={{ flex: 1, backgroundColor: '#0a0b12' }}>
        {children}
      </View>
    </ThemeContext.Provider>
  );
};

export const useTheme = () => React.useContext(ThemeContext);
TP
fi

echo "📄 Cập nhật app/_layout.tsx với ThemeProvider..."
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
          <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
          <Stack.Screen name="debug" options={{ presentation: 'modal', title: 'Debug Logs' }} />
        </Stack>
      </ErrorBoundary>
    </ThemeProvider>
  );
}
LAYOUT

echo "✅ Đã sửa lỗi ThemeProvider. Build lại app..."
