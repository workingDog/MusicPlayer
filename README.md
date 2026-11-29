# MusicPlayer

**MusicPlayer** is a music player for playing my music collection.

No fancy dark theme or album artworks as the main features. The app is focused on playing the music and when available display the artwork and **lyrics** if desired.

The app can recursively import folders of songs. It can also import individual songs. 
Supports "mp3", "m4a", "aac", "wav", "aiff", "caf", "flac" audio formats.

My setup is a large set of folders named with the artist, album or band. Each folder contains audio files, in my case mp3. Each audio file is titled with the name of the song. The folder and audio file names are used to display the artist and song title. 

The app stores references to the imported songs as **security-scoped bookmark** in a SwiftData database, rather than storing the audio files themselves.


<p float="left">
  <img src="ScreenShots/s1.png"  width="200"  height="400" />
  <img src="ScreenShots/s2.png"  width="200"  height="400" /> 
  <img src="ScreenShots/s3.png"  width="200"  height="400" /> 
  <img src="ScreenShots/s4.png"  width="200"  height="400" /> 
  <img src="ScreenShots/s5.png"  width="200"  height="400" /> 
  <img src="ScreenShots/s6.png"  width="200"  height="400" /> 
</p>


### Dependencies

-   [LRCLIBKit](https://github.com/workingDog/LRCLIBKit) 

-   [YAMLDecoder](https://github.com/jpsim/Yams)

-   [AudioStreaming](https://github.com/dimitris-c/AudioStreaming)
