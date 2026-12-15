Dungeons of Daggorath - Windows build
=====================================

A Windows build of the free "Dungeons of Daggorath PC-Port" (v0.5.1), based on the
original 1982 TRS-80 Color Computer game by Douglas J. Morgan / DynaMicro.

HOW TO RUN
  1. Unzip the whole folder somewhere you can write to (for example your Desktop or
     C:\Games). Do not run it from inside the zip file.
  2. Double-click DungeonsOfDaggorath.exe.

  The game starts in a 1024x768 window. Press Esc in the game for the menu
  (full screen, volume, etc.).

SMARTSCREEN
  This program is not code-signed, so Windows SmartScreen may say "Windows protected
  your PC". Click "More info", then "Run anyway". Some antivirus tools may also
  complain about unsigned games; the source code is public (see below).

FILES
  DungeonsOfDaggorath.exe            the game
  SDL.dll, SDL2.dll, SDL_mixer.dll   required libraries (keep them next to the .exe)
  sound\   sound effects             conf\opts.ini   options
  saved\   saved games (ZSAVE / ZLOAD)
  howtoplay.txt, readme.txt          how to play / original port notes
  license\                           Douglas J. Morgan's license grant and the LGPL text
  THIRD-PARTY-NOTICES.txt            licences of the bundled libraries

Options and saved games are stored in this folder (like earlier Windows builds), so
keep the folder somewhere your account can write to (not C:\Program Files).

CREDITS
  Dungeons of Daggorath (c) 1982 Douglas J. Morgan / DynaMicro. Original creators:
  Douglas J. Morgan, Phillip C. Landmeier, April Landmeier, Keith Kiyohara.
  Distributed under Mr. Morgan's license grant (license\license.txt).
  PC-Port by Richard Hunerlach, with enhancements by Dan Gendreau and WAV files by
  Tim Lindner. Linux port: gondur. macOS and Windows builds: George Harrison.

SOURCE
  https://github.com/dnpgeorge/dungeons-of-daggorath  (see windows/build-windows.sh)

