/// Saves [content] as a file the user can open. Only the web build downloads it; elsewhere nothing happens (returns false).
Future<bool> downloadTextFile(String fileName, String content, {String mimeType = 'text/csv'}) async => false;
