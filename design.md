# XiaoZhi AI Pro Mobile - Design Plan

## App Overview

XiaoZhi AI Pro Mobile is an intelligent assistant application that combines conversational AI with music discovery and playback capabilities. The app targets Android users who want seamless access to AI-powered chat and music streaming.

## Screen List

1. **Home/Chat Screen** — Main conversation interface with AI assistant
2. **Music Search Screen** — Search and discover songs from Zing MP3
3. **Music Player Screen** — Full-screen player with playback controls
4. **Settings Screen** — App configuration and preferences

## Primary Content and Functionality

### Home/Chat Screen
- Chat message list (user and AI responses)
- Text input field with send button
- Voice input button (microphone icon)
- Clear conversation button
- Scrollable message history

### Music Search Screen
- Search input field
- Search results list with song cards
- Each card shows: song title, artist, album art thumbnail
- Play button on each card to add to queue
- Favorite/bookmark button

### Music Player Screen
- Large album art display
- Song title and artist name
- Current time and total duration
- Progress bar/slider
- Playback controls: previous, play/pause, next
- Volume control
- Queue/playlist view
- Share button

### Settings Screen
- Theme toggle (light/dark mode)
- Language selection
- About app section
- Clear cache option
- Logout button (if auth is added)

## Key User Flows

### Chat Flow
1. User opens app → Chat screen loads
2. User types message or taps microphone
3. Message appears in chat
4. AI response loads and displays
5. User can continue conversation or switch to music

### Music Discovery Flow
1. User taps Music Search tab
2. User enters search query
3. Results display as scrollable list
4. User taps play button on a song
5. Music Player opens with playback starting
6. User can control playback or return to search

### Playback Flow
1. User selects song from search results
2. Music Player screen opens
3. Song plays with progress tracking
4. User can pause, skip, or adjust volume
5. User can return to search or chat

## Color Choices

**Primary Brand Colors:**
- **Primary Accent**: Deep Purple (#6366F1) — represents AI intelligence
- **Secondary**: Cyan/Teal (#06B6D4) — represents music/energy
- **Background**: Dark Navy (#0F172A) — modern, professional
- **Surface**: Slate Gray (#1E293B) — card backgrounds
- **Text Primary**: White (#FFFFFF)
- **Text Secondary**: Light Gray (#94A3B8)
- **Success**: Emerald Green (#10B981)
- **Warning**: Amber (#F59E0B)
- **Error**: Red (#EF4444)

**Theme Support:**
- Light mode: White backgrounds with dark text
- Dark mode: Dark backgrounds with light text (default for music apps)

## Navigation Structure

- **Tab Bar Navigation** (bottom):
  - Chat (home icon)
  - Music Search (search icon)
  - Settings (gear icon)

- **Modal Navigation**:
  - Music Player opens as modal/overlay from search results
  - Settings opens as screen

## Design Principles

1. **One-Handed Usage**: All interactive elements positioned within thumb reach
2. **Portrait Orientation**: Optimized for 9:16 aspect ratio
3. **iOS-Like Polish**: Smooth animations, clear feedback, intuitive gestures
4. **Minimalist Layout**: Focus on content, reduce visual clutter
5. **Accessibility**: Large touch targets (minimum 44x44 points), high contrast text
