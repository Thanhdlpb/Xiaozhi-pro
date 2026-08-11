import React, { useState, useRef, useEffect } from 'react';
import {
  View,
  Text,
  TextInput,
  TouchableOpacity,
  FlatList,
  ActivityIndicator,
} from 'react-native';
import { ScreenContainer } from '@/components/screen-container';
import { useColors } from '@/hooks/use-colors';

interface Message {
  id: string;
  text: string;
  sender: 'user' | 'ai';
  timestamp: Date;
}

export default function ChatScreen() {
  const colors = useColors();
  const [messages, setMessages] = useState<Message[]>([
    {
      id: '1',
      text: 'Hello! I am XiaoZhi AI Pro. How can I help you today?',
      sender: 'ai',
      timestamp: new Date(),
    },
  ]);
  const [inputText, setInputText] = useState('');
  const [isLoading, setIsLoading] = useState(false);
  const flatListRef = useRef<FlatList>(null);

  useEffect(() => {
    if (flatListRef.current && messages.length > 0) {
      flatListRef.current.scrollToEnd({ animated: true });
    }
  }, [messages]);

  const handleSendMessage = () => {
    if (!inputText.trim()) return;

    const userMessage: Message = {
      id: Date.now().toString(),
      text: inputText,
      sender: 'user',
      timestamp: new Date(),
    };

    setMessages((prev) => [...prev, userMessage]);
    setInputText('');
    setIsLoading(true);

    setTimeout(() => {
      const aiMessage: Message = {
        id: (Date.now() + 1).toString(),
        text: 'This is a simulated response. Connect to real API for smart replies.',
        sender: 'ai',
        timestamp: new Date(),
      };
      setMessages((prev) => [...prev, aiMessage]);
      setIsLoading(false);
    }, 1500);
  };

  const handleClearChat = () => {
    setMessages([
      {
        id: '1',
        text: 'Hello! I am XiaoZhi AI Pro. How can I help you today?',
        sender: 'ai',
        timestamp: new Date(),
      },
    ]);
  };

  const renderMessage = ({ item }: { item: Message }) => (
    <View className={`flex-row mb-3 ${item.sender === 'user' ? 'justify-end' : 'justify-start'}`}>
      <View
        className={`max-w-xs px-4 py-3 rounded-2xl ${
          item.sender === 'user'
            ? 'bg-primary rounded-br-none'
            : 'bg-surface rounded-bl-none'
        }`}
      >
        <Text className={`text-base ${item.sender === 'user' ? 'text-white' : 'text-foreground'}`}>
          {item.text}
        </Text>
      </View>
    </View>
  );

  return (
    <ScreenContainer className="flex-1 bg-background">
      <View className="flex-1 flex-col">
        <View className="flex-row items-center justify-between px-4 py-3 border-b border-border">
          <Text className="text-xl font-bold text-foreground">XiaoZhi AI Pro</Text>
          <TouchableOpacity onPress={handleClearChat} className="p-2 rounded-lg active:bg-surface">
            <Text className="text-xs text-muted">Clear</Text>
          </TouchableOpacity>
        </View>

        <FlatList
          ref={flatListRef}
          data={messages}
          renderItem={renderMessage}
          keyExtractor={(item) => item.id}
          contentContainerStyle={{ padding: 16, flexGrow: 1 }}
          scrollEnabled={true}
          onContentSizeChange={() => flatListRef.current?.scrollToEnd({ animated: true })}
        />

        {isLoading && (
          <View className="px-4 py-2 flex-row items-center">
            <ActivityIndicator color={colors.primary} size="small" />
            <Text className="ml-2 text-muted text-sm">Thinking...</Text>
          </View>
        )}

        <View className="border-t border-border px-4 py-3 bg-background">
          <View className="flex-row items-center gap-2">
            <TextInput
              value={inputText}
              onChangeText={setInputText}
              placeholder="Type message..."
              placeholderTextColor={colors.muted}
              className="flex-1 px-4 py-2 rounded-full bg-surface text-foreground"
              multiline
              maxLength={500}
            />
            <TouchableOpacity
              onPress={handleSendMessage}
              disabled={!inputText.trim() || isLoading}
              className={`p-2 rounded-lg ${inputText.trim() && !isLoading ? 'active:bg-surface' : 'opacity-50'}`}
            >
              <Text className="text-primary font-bold">Send</Text>
            </TouchableOpacity>
          </View>
        </View>
      </View>
    </ScreenContainer>
  );
}
