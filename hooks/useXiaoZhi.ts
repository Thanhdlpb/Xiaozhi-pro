import { useEffect, useState, useRef } from 'react';
import { Audio } from 'expo-av';
import * as FileSystem from 'expo-file-system';
import { initXiaoZhiClient, sendText, startListening, stopListening, sendAudioOpus, encodePcmToOpus, closeClient } from '@/lib/xiaozhiClient';
import { pcmToFloat32, createWavFile } from '@/lib/audioUtils';
import { AUDIO_SAMPLE_RATE } from '@/lib/config';
import AudioRecord from 'react-native-audio-record';
import { linearResample } from '@/lib/resample';

export const useXiaoZhi = () => {
  const [status, setStatus] = useState('Đang kết nối...');
  const [emotion, setEmotion] = useState('✨');
  const [messages, setMessages] = useState<{ role: string; content: string }[]>([]);
  const [isMicOn, setIsMicOn] = useState(false);
  const soundRef = useRef<Audio.Sound | null>(null);
  const pcmQueueRef = useRef<Float32Array[]>([]);
  const isPlayingRef = useRef(false);
  const micRef = useRef<any>(null);
  const isMounted = useRef(true);

  const drainAudioQueue = async () => {
    if (isPlayingRef.current || pcmQueueRef.current.length === 0) return;
    isPlayingRef.current = true;
    const targetSamples = AUDIO_SAMPLE_RATE * 0.35;
    let total = 0;
    const chunks: Float32Array[] = [];
    while (pcmQueueRef.current.length > 0 && total < targetSamples) {
      const chunk = pcmQueueRef.current.shift()!;
      chunks.push(chunk);
      total += chunk.length;
    }
    if (total === 0) { isPlayingRef.current = false; return; }
    const all = new Float32Array(total);
    let offset = 0;
    for (const chunk of chunks) {
      all.set(chunk, offset);
      offset += chunk.length;
    }
    const int16 = new Int16Array(all.length);
    for (let i = 0; i < all.length; i++) {
      const s = Math.max(-1, Math.min(1, all[i]));
      int16[i] = s * 32767;
    }
    const wavBuffer = createWavFile(int16, AUDIO_SAMPLE_RATE);
    const base64 = btoa(String.fromCharCode(...new Uint8Array(wavBuffer)));
    const fileUri = FileSystem.documentDirectory + 'temp_audio.wav';
    await FileSystem.writeAsStringAsync(fileUri, base64, { encoding: FileSystem.EncodingType.Base64 });

    const { sound } = await Audio.Sound.createAsync(
      { uri: fileUri },
      { shouldPlay: true }
    );
    soundRef.current = sound;
    sound.setOnPlaybackStatusUpdate(async (status) => {
      if (status.isLoaded && status.didJustFinish) {
        isPlayingRef.current = false;
        soundRef.current = null;
        await FileSystem.deleteAsync(fileUri);
        if (pcmQueueRef.current.length > 0 && isMounted.current) {
          await drainAudioQueue();
        }
      }
    });
  };

  const onAudioReceived = (pcm: Int16Array) => {
    const float32 = new Float32Array(pcm.length);
    for (let i = 0; i < pcm.length; i++) {
      float32[i] = pcm[i] / 32768.0;
    }
    pcmQueueRef.current.push(float32);
    if (!isPlayingRef.current) {
      drainAudioQueue();
    }
  };

  const onMessageReceived = (type: string, data: any) => {
    if (type === 'hello') {
      setStatus('Sẵn sàng');
    } else if (type === 'goodbye' || type === 'close') {
      setStatus('Mất kết nối');
      setIsMicOn(false);
    } else if (type === 'state') {
      const newState = data.state || '';
      setStatus(newState);
      if (newState.includes('phát') || newState.includes('Đang phát')) {
        if (isMicOn) stopMic();
      } else {
        if (!isMicOn) startMic();
      }
    } else if (type === 'emotion') {
      setEmotion(data.emotion || '✨');
    } else if (type === 'message') {
      setMessages(prev => [...prev, { role: data.role, content: data.content }]);
    } else if (type === 'llm') {
      if (data.text) setEmotion(data.text);
    } else if (type === 'stt') {
      if (data.text) {
        setMessages(prev => [...prev, { role: 'user', content: data.text }]);
      }
    } else if (type === 'tts') {
      if (data.state === 'sentence_start' && data.text) {
        setMessages(prev => [...prev, { role: 'assistant', content: data.text }]);
      }
    }
  };

  useEffect(() => {
    AudioRecord.init({
      sampleRate: 16000,
      channels: 1,
      bitsPerSample: 16,
      audioSource: 6,
      wavFile: 'recording.wav',
    });
    micRef.current = AudioRecord;

    initXiaoZhiClient(onMessageReceived, onAudioReceived)
      .then(() => setStatus('Sẵn sàng'))
      .catch((err) => {
        console.error('Init client error', err);
        setStatus('Lỗi kết nối');
      });

    return () => {
      isMounted.current = false;
      if (micRef.current) micRef.current.stop();
      closeClient();
      if (soundRef.current) soundRef.current.unloadAsync();
    };
  }, []);

  const startMic = () => {
    if (isMicOn || !micRef.current) return;
    try {
      micRef.current.start();
      setIsMicOn(true);
      startListening();
      micRef.current.on('data', (data: any) => {
        if (!isMicOn) return;
        const pcm16 = new Int16Array(data);
        const pcm24 = linearResample(pcm16, 16000, AUDIO_SAMPLE_RATE);
        const opus = encodePcmToOpus(pcm24);
        if (opus) {
          sendAudioOpus(opus);
        }
      });
    } catch (e) {
      console.error('startMic error', e);
    }
  };

  const stopMic = () => {
    if (!isMicOn || !micRef.current) return;
    try {
      micRef.current.stop();
      setIsMicOn(false);
      stopListening();
    } catch (e) {
      console.error('stopMic error', e);
    }
  };

  const handleSendText = (text: string) => {
    if (text.trim()) {
      sendText(text);
      setMessages(prev => [...prev, { role: 'user', content: text }]);
    }
  };

  return {
    status,
    emotion,
    messages,
    isMicOn,
    sendText: handleSendText,
    startMic,
    stopMic,
  };
};
