import React, { useState } from 'react';
import {
  View,
  Text,
  TouchableOpacity,
  ScrollView,
  Switch,
} from 'react-native';
import { ScreenContainer } from '@/components/screen-container';
import { useColors } from '@/hooks/use-colors';

export default function SettingsScreen() {
  const colors = useColors();
  const [darkMode, setDarkMode] = useState(true);
  const [notifications, setNotifications] = useState(true);

  const SettingItem = ({ label, value, onToggle }: { label: string; value: boolean; onToggle: () => void }) => (
    <View className="flex-row items-center justify-between px-4 py-4 border-b border-border">
      <Text className="text-base text-foreground">{label}</Text>
      <Switch
        value={value}
        onValueChange={onToggle}
        trackColor={{ false: colors.border, true: colors.primary }}
      />
    </View>
  );

  const SettingButton = ({ label, onPress }: { label: string; onPress: () => void }) => (
    <TouchableOpacity
      onPress={onPress}
      className="flex-row items-center justify-between px-4 py-4 border-b border-border active:bg-surface"
    >
      <Text className="text-base text-foreground">{label}</Text>
      <Text className="text-muted">&gt;</Text>
    </TouchableOpacity>
  );

  return (
    <ScreenContainer className="flex-1 bg-background">
      <ScrollView className="flex-1">
        <View className="px-4 py-4">
          <Text className="text-2xl font-bold text-foreground">Settings</Text>
        </View>

        {/* Display Section */}
        <View className="mt-4">
          <Text className="px-4 py-2 text-sm font-semibold text-muted uppercase">Display</Text>
          <SettingItem
            label="Dark Mode"
            value={darkMode}
            onToggle={() => setDarkMode(!darkMode)}
          />
        </View>

        {/* Notifications Section */}
        <View className="mt-4">
          <Text className="px-4 py-2 text-sm font-semibold text-muted uppercase">Notifications</Text>
          <SettingItem
            label="Enable Notifications"
            value={notifications}
            onToggle={() => setNotifications(!notifications)}
          />
        </View>

        {/* About Section */}
        <View className="mt-4">
          <Text className="px-4 py-2 text-sm font-semibold text-muted uppercase">About</Text>
          <SettingButton
            label="App Version"
            onPress={() => console.log('Version info')}
          />
          <SettingButton
            label="Privacy Policy"
            onPress={() => console.log('Privacy policy')}
          />
          <SettingButton
            label="Terms of Service"
            onPress={() => console.log('Terms')}
          />
        </View>

        {/* Actions Section */}
        <View className="mt-6 mb-8">
          <TouchableOpacity className="mx-4 p-4 rounded-lg bg-error items-center">
            <Text className="text-white font-semibold">Clear Cache</Text>
          </TouchableOpacity>
          <TouchableOpacity className="mx-4 mt-2 p-4 rounded-lg border border-error items-center">
            <Text className="text-error font-semibold">Logout</Text>
          </TouchableOpacity>
        </View>
      </ScrollView>
    </ScreenContainer>
  );
}
