# Builds Phone app\Alice.apk from the files here. Needs, in the folder given with -Tools: build-tools and platform-36 from Google's Android SDK,
# and vosk\vosk, vosk\jna (the unpacked Android libraries) and vosk\model (the small English speech model). -Jdk is a Java 21 bin folder.
# signing.p12 is made the first time with the password you give. Keep it: Android only accepts updates signed with the same key.
param([Parameter(Mandatory)][string]$Tools, [Parameter(Mandatory)][string]$Jdk, [Parameter(Mandatory)][string]$Password)
$ErrorActionPreference = 'Stop'
$out = "$tools\out"; $here = $PSScriptRoot
$bt = Split-Path (Get-ChildItem "$tools\build-tools" -Recurse -Filter aapt2.exe | Select-Object -First 1).FullName
$jar = (Get-ChildItem "$tools\platform-36" -Recurse -Filter android.jar | Select-Object -First 1).FullName
if (Test-Path $out) { Remove-Item -LiteralPath $out -Recurse -Force }
foreach ($d in "$out\res\values", "$out\res\mipmap-anydpi-v26", "$out\res\drawable-nodpi", "$out\classes", "$out\dex") { [void][IO.Directory]::CreateDirectory($d) }
function Assert-Good($what) { if ($LASTEXITCODE -ne 0) { throw "$what failed ($LASTEXITCODE)" } }

# Icon and colours.
Copy-Item (Join-Path $here '..\Pictures\alice.png') "$out\res\drawable-nodpi\alice.png"
$utf = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$out\res\drawable-nodpi\front.xml", '<?xml version="1.0" encoding="utf-8"?><inset xmlns:android="http://schemas.android.com/apk/res/android" android:drawable="@drawable/alice" android:inset="17%"/>', $utf)
[IO.File]::WriteAllText("$out\res\mipmap-anydpi-v26\icon.xml", '<?xml version="1.0" encoding="utf-8"?><adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/back"/><foreground android:drawable="@drawable/front"/></adaptive-icon>', $utf)
[IO.File]::WriteAllText("$out\res\values\values.xml", '<?xml version="1.0" encoding="utf-8"?><resources><color name="back">#FF150506</color><style name="Alice" parent="@android:style/Theme.Material.NoActionBar"><item name="android:colorAccent">#FFFF3B3B</item><item name="android:windowBackground">@color/back</item><item name="android:statusBarColor">@android:color/transparent</item><item name="android:navigationBarColor">@android:color/transparent</item></style></resources>', $utf)

[IO.File]::WriteAllText("$out\res\drawable-nodpi\note.xml", '<?xml version="1.0" encoding="utf-8"?><vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24"><path android:fillColor="#FFFFFFFF" android:pathData="M12,3a9,9 0,1 0,0 18a9,9 0,1 0,0 -18M12,5a7,7 0,1 1,0 14a7,7 0,1 1,0 -14" android:fillType="evenOdd"/><path android:fillColor="#FFFFFFFF" android:pathData="M12,8a4,4 0,1 0,0 8a4,4 0,1 0,0 -8"/></vector>', $utf)

& "$bt\aapt2.exe" compile --dir "$out\res" -o "$out\res.zip"; Assert-Good 'compiling pictures'
& "$bt\aapt2.exe" link -I $jar --manifest "$here\AndroidManifest.xml" -o "$out\base.apk" --java "$out\gen" "$out\res.zip"; Assert-Good 'linking'
# Vosk, the free speech program that waits for her name, and its English speech files.
$vosk = "$tools\vosk"; $parts = "$vosk\vosk\classes.jar", "$vosk\jna\classes.jar"
[void][IO.Directory]::CreateDirectory("$out\add\lib\arm64-v8a")
Copy-Item "$vosk\vosk\jni\arm64-v8a\libvosk.so", "$vosk\jna\jni\arm64-v8a\libjnidispatch.so" "$out\add\lib\arm64-v8a"
if (-not (Test-Path "$vosk\speech.zip")) { & "$jdk\jar.exe" cfM "$vosk\speech.zip" -C (Get-ChildItem "$vosk\model" -Directory | Select-Object -First 1).FullName .; Assert-Good 'packing the speech files' }
# Too big for the app: it fetches this from the PC once, and checks that it is exactly this file.
Copy-Item "$vosk\speech.zip" "$(Split-Path $here)\Phone app\speech.zip" -Force
[IO.File]::WriteAllText("$out\gen\Speech.java", "package home.alice.app; final class Speech { static final String SHA256 = `"$((Get-FileHash "$vosk\speech.zip" -Algorithm SHA256).Hash.ToLowerInvariant())`"; }", $utf)
$src = @(Get-ChildItem "$here\src", "$out\gen" -Recurse -Filter *.java | ForEach-Object FullName)
[IO.File]::WriteAllLines("$out\sources.txt", [string[]]($src | ForEach-Object { '"' + $_.Replace('\', '/') + '"' }), $utf)
& "$jdk\javac.exe" -encoding UTF-8 -source 17 -target 17 -nowarn -Xlint:-options -classpath "$jar;$($parts -join ';')" -d "$out\classes" "@$out\sources.txt"; Assert-Good 'javac'
$classes = @(Get-ChildItem "$out\classes" -Recurse -Filter *.class | ForEach-Object FullName)
& "$jdk\java.exe" -cp "$bt\lib\d8.jar" com.android.tools.r8.D8 --release --min-api 29 --lib $jar --output "$out\dex" $classes $parts; Assert-Good 'd8'
Push-Location "$out\dex"; try { & "$jdk\jar.exe" uf "$out\base.apk" classes.dex; Assert-Good 'adding code' } finally { Pop-Location }
& "$jdk\jar.exe" uf "$out\base.apk" -C "$out\add" .; Assert-Good 'adding the speech program'
& "$bt\zipalign.exe" -f -p 4 "$out\base.apk" "$out\aligned.apk"; Assert-Good 'zipalign'
# Android only accepts updates signed with the same key, so this file is kept.
$store = "$here\signing.p12"
if (-not (Test-Path $store)) { & "$jdk\keytool.exe" -genkeypair -keystore $store -storetype PKCS12 -storepass $Password -alias alice -keyalg RSA -keysize 3072 -validity 10000 -dname 'CN=Alice home app'; Assert-Good 'keytool' }
$apk = Join-Path $here '..\Phone app\Alice.apk'
& "$jdk\java.exe" -jar "$bt\lib\apksigner.jar" sign --ks $store --ks-pass "pass:$Password" --out $apk "$out\aligned.apk"; Assert-Good 'signing'
& "$jdk\java.exe" -jar "$bt\lib\apksigner.jar" verify --min-sdk-version 29 $apk; Assert-Good 'checking the signature'
Remove-Item "$apk.idsig" -ErrorAction SilentlyContinue
& "$bt\aapt2.exe" dump badging $apk | Select-String "^package|^application:|targetSdk|uses-permission"
"BUILT: $([math]::Round((Get-Item $apk).Length / 1KB)) KB"
