import * as FileSystem from 'expo-file-system';
const LOG_FILE = FileSystem.documentDirectory + 'app.log';
export async function logToFile(msg: string, data?: any) {
  try {
    const entry = `[${new Date().toISOString()}] ${msg} ${data ? JSON.stringify(data) : ''}\n`;
    await FileSystem.writeAsStringAsync(LOG_FILE, entry, { encoding: FileSystem.EncodingType.UTF8, append: true });
  } catch {}
}
export async function getLogs() {
  try { return await FileSystem.readAsStringAsync(LOG_FILE); } catch { return 'No logs'; }
}
export async function clearLogs() {
  try { await FileSystem.writeAsStringAsync(LOG_FILE, ''); } catch {}
}
