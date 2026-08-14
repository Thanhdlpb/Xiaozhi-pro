import { useState } from 'react';
export const useXiaoZhi = () => {
  const [status, setStatus] = useState('Sẵn sàng');
  const [emotion, setEmotion] = useState('✨');
  const [messages, setMessages] = useState<{role:string,content:string}[]>([]);
  const [isMicOn, setIsMicOn] = useState(false);
  const sendText = (text: string) => {
    if (!text.trim()) return;
    setMessages(prev => [...prev, { role: 'user', content: text }]);
    setTimeout(() => {
      setMessages(prev => [...prev, { role: 'assistant', content: 'Xin chào! Tôi là XiaoZhi AI.' }]);
    }, 300);
  };
  return { status, emotion, messages, isMicOn, sendText };
};
