import Foundation
let lines = Line.parse("[ti:Title]\n[00:02.3][00:01]one\n[00:nan]bad\n[00:91]bad")
precondition(lines.map(\.time) == [1,2.3])
precondition(AudioSource("https://example.org/a.FLAC?token=test")?.filename == "a.FLAC")
for bad in ["file:///a.mp3","http://a/b.mp3","https://a/.b.mp3","https://user:pw@host/test.aac","https://a/a.exe","https://a/a.mp3#b"] {
    precondition(AudioSource(bad) == nil)
}
var rate = Rate(time:0)
precondition(rate.sample(100,at:0.2) == nil)
precondition(rate.sample(2000,at:0.5) == 4000)
precondition(rate.sample(3000,at:1.5) == 1000)
let data = try JSONEncoder().encode(Library(current:"track",seconds:42))
let decoded = try JSONDecoder().decode(Library.self,from:data)
precondition(decoded.seconds == 42 && decoded.current == "track")
print("Shared Swift checks passed")
