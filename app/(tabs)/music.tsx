import React, { useState } from 'react';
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

interface Song {
  id: string;
  title: string;
  artist: string;
  album: string;
  duration: string;
}

export default function MusicSearchScreen() {
  const colors = useColors();
  const [searchText, setSearchText] = useState('');
  const [songs, setSongs] = useState<Song[]>([]);
  const [isLoading, setIsLoading] = useState(false);

  const handleSearch = () => {
    if (!searchText.trim()) return;

    setIsLoading(true);
    setTimeout(() => {
      setSongs([
        {
          id: '1',
          title: 'Song Title 1',
          artist: 'Artist Name',
          album: 'Album Name',
          duration: '3:45',
        },
        {
          id: '2',
          title: 'Song Title 2',
          artist: 'Another Artist',
          album: 'Another Album',
          duration: '4:12',
        },
        {
          id: '3',
          title: 'Song Title 3',
          artist: 'Third Artist',
          album: 'Third Album',
          duration: '3:30',
        },
      ]);
      setIsLoading(false);
    }, 1000);
  };

  const renderSongItem = ({ item }: { item: Song }) => (
    <TouchableOpacity className="flex-row items-center p-4 border-b border-border">
      <View className="flex-1">
        <Text className="text-base font-semibold text-foreground">{item.title}</Text>
        <Text className="text-sm text-muted mt-1">{item.artist}</Text>
        <Text className="text-xs text-muted mt-1">{item.album}</Text>
      </View>
      <Text className="text-sm text-muted mr-4">{item.duration}</Text>
      <TouchableOpacity className="p-2 rounded-lg bg-primary">
        <Text className="text-white font-bold">Play</Text>
      </TouchableOpacity>
    </TouchableOpacity>
  );

  return (
    <ScreenContainer className="flex-1 bg-background">
      <View className="flex-1 flex-col">
        <View className="px-4 py-4 border-b border-border">
          <Text className="text-xl font-bold text-foreground mb-4">Music Search</Text>
          <View className="flex-row items-center gap-2">
            <TextInput
              value={searchText}
              onChangeText={setSearchText}
              placeholder="Search songs, artists..."
              placeholderTextColor={colors.muted}
              className="flex-1 px-4 py-2 rounded-full bg-surface text-foreground"
            />
            <TouchableOpacity
              onPress={handleSearch}
              className="p-2 rounded-lg bg-primary"
            >
              <Text className="text-white font-bold">Search</Text>
            </TouchableOpacity>
          </View>
        </View>

        {isLoading ? (
          <View className="flex-1 items-center justify-center">
            <ActivityIndicator color={colors.primary} size="large" />
            <Text className="text-muted mt-4">Searching...</Text>
          </View>
        ) : songs.length > 0 ? (
          <FlatList
            data={songs}
            renderItem={renderSongItem}
            keyExtractor={(item) => item.id}
            scrollEnabled={true}
          />
        ) : (
          <View className="flex-1 items-center justify-center">
            <Text className="text-muted text-center">
              {searchText ? 'No songs found' : 'Search for songs to get started'}
            </Text>
          </View>
        )}
      </View>
    </ScreenContainer>
  );
}
