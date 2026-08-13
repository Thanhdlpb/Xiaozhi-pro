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
