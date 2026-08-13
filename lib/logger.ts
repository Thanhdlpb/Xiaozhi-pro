import * as FileSystem from 'expo-file-system';

const LOG_FILE = FileSystem.documentDirectory + 'app.log';

export async function logToFile(message: string, data?: any) {
  try {
    const timestamp = new Date().toISOString();
    let logEntry = `[${timestamp}] ${message}`;
    if (data) {
      logEntry += ' ' + JSON.stringify(data, null, 2);
    }
    logEntry += '\n';
    await FileSystem.writeAsStringAsync(LOG_FILE, logEntry, {
      encoding: FileSystem.EncodingType.UTF8,
      append: true,
    });
  } catch (e) {
    console.warn('Failed to write log:', e);
  }
}

export async function getLogs() {
  try {
    return await FileSystem.readAsStringAsync(LOG_FILE);
  } catch (e) {
    return '';
  }
}

// Global error handler
export function setupGlobalErrorHandler() {
  // Bắt lỗi JS runtime
  const originalError = console.error;
  console.error = (...args) => {
    logToFile('console.error', args);
    originalError(...args);
  };

  // Bắt lỗi promise unhandled
  if (typeof ErrorUtils !== 'undefined' && ErrorUtils.setGlobalHandler) {
    const originalHandler = ErrorUtils.getGlobalHandler();
    ErrorUtils.setGlobalHandler((error, isFatal) => {
      logToFile('Global error', { error: error?.toString(), isFatal });
      originalHandler(error, isFatal);
    });
  }
}
