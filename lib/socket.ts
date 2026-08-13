import io from 'socket.io-client';

let socket: any = null;

export const getSocket = (url: string = 'http://localhost:5000') => {
  if (!socket) {
    socket = io(url, {
      transports: ['websocket'],
      autoConnect: false,
    });
  }
  return socket;
};

export const disconnectSocket = () => {
  if (socket) {
    socket.disconnect();
    socket = null;
  }
};
