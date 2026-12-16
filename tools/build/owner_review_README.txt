Blood & Sovereignty - owner review build (M14)
==============================================

Start it: double-click BloodAndSovereignty_OwnerReview.exe (keep the .pck file next to it).

Its own data folder
  Everything this build saves or writes - saves, the autosave, audio settings, logs and the
  graphics cache - goes ONLY to:

      %APPDATA%\BloodAndSovereignty_OwnerReview\
      (usually C:\Users\<you>\AppData\Roaming\BloodAndSovereignty_OwnerReview\)

  It never uses the normal game folder (%APPDATA%\Godot\app_userdata\Blood & Sovereignty\),
  where your own saves and settings stay untouched. What keeps everything out of the normal
  folder - its logs and graphics cache included - is this build's own folder setting, which
  takes effect as the game starts, before anything is written. That was verified on the
  exported build. As a second safeguard, if the build ever found itself pointed at another
  folder, it shows an error and closes before reading or writing your saves or settings there.

Start over with a clean profile
  Close the game, then delete only this folder:

      %APPDATA%\BloodAndSovereignty_OwnerReview\

  (Paste %APPDATA% into the Explorer address bar to get there.) Nothing else needs deleting.

Night length: the same as the normal build (960 seconds of play per night).
