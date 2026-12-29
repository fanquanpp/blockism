extends SceneTree
## Input-only traversal recipes. Run one strip for debugging or all in sequence.
## m = walk, j = jump, d = double jump, a = press ability, h = hold ability.
var g: Main
var failed := false
var start := 0.0
var expected := 0
var path := "user://.route_%d.cfg" % OS.get_process_id()
var tick := 0
var verbose := OS.get_environment("CITY_TRACE")=="1"
var actor: Player:
	get: return g.roster.leader()

const PATHS := [
	"m4 j6.2 j10.5 gate",
	"0 d4.9 d7 d10.6 gate",
	"flip m13 flip gate",
	"m4 a m9 a j12.5 gate",
	"m7 a m15.8 gate",
	"m6.9 forward m3.8 m15 gate",
	"m7.1 a 4 m5 j8.6 m16 gate",
	"m4.4 4 m3 j6.9 m15 gate",
	"j5 m9 m13 gate",
	"5 m14.7 4 m12.7 3 m10.7 2 flip m8.7 flip 1 m6.7 0 m4.7 5 gate"
]
const ROUTES := [
	"0 m7 j10.5 m12 j15 m17.7 j21.4 d27 end",
	"0 m5.3 d8 m9.6 j13 m15.3 j17.9 m18.7 d23 end",
	"1 m9.8 0 m8 j9.8 d11.42 m14.2 j18.8 d22 end",
	"2 m4 flip m15 flip flip m23 flip end",
	"2 flip m7.9 1 j2.6 m4.4 0 m3 j6 m9 j12 m15 d16 m18.6 wait38 d23 d26.6 end",
	"1 m6.3 j9.1 m10.7 j13.5 m15.1 j18.4 m20.6 j23.6 end",
	"1 m9.5 h 0 m7.5 j9.5 m10.9 m14.7 end",
	"1 j4 m9.1 0 m7 j9.1 d10.7 m13.2 m15.5 d18.6 wait38 d22 d26 end",
	"2 flip m10.2 1 m18.4 0 m16.4 j18.4 d19.8 end",
	"3 m5 a m9.9 a m12 d15.5 m18.65 j22 end",
	"3 m11.6 0 m10 j13 m15.6 m20 j22.1 end",
	"3 m2.8 a m12.65 a m14.6 j17.5 m19.7 j22 end",
	"3 m4.6 j7.5 m8.3 j11.4 m15.5 a wait32 a m19.6 j22.8 end",
	"3 m3 a m5.48 a m9.7 j12 m16 0 m9.6 j12 m14.9 j18.95 m21.3 d24.6 d27.9 end",
	"2 flip m10.1 flip 3 m8.5 j12 m15.5 a m19.9 a end",
	"3 m2.8 a m15.6 a 0 m13 j17.5 m19.7 d23 end",
	"4 m5.7 a m9.8 a j13 m14.65 a j16.2 m18.7 j22 end",
	"4 m5.7 a m15 3 m13.5 a m19.5 a end",
	"4 m6.6 a m13.35 3 m8.5 j11.3 d14.7 a m16.45 4 a 3 m21.6 a end",
	"4 m6.15 d9.3 m11 d14.7 m16 j19 m21.35 d24.3 end",
	"4 m6.7 a m15.7 0 m13 j17 d19.6 m22.7 d26.9 end",
	"2 m5 a m15 a 4 m13.7 j17 m20 end",
	"0 m6.85 1 m4.4 j8 m9.7 d11.6 m13.6 j15.4 j18.5 j21.3 j24 end",
	"5 m7.1 a 4 m5 j8.6 m17.5 end",
	"5 m6.7 a 4 m5 j8 m16.65 a m24 0 m5 j8 m22 j26.6 end",
	"5 m7.2 a early_swing m17.1 j20.7 end",
	"5 m5.4 a wait145 0 m3.2 j6.4 d11 d15.8 m17.6 m20.6 wait80 d23.6 d27 end",
	"0 m6.7 b13 5 m6.82 j9.45 d14.8 d16.9 m18.2 sync r24.55 d28 end",
	"1 m9 0 m7 j9 d10.9 m11.9 d16.8 m18.65 j21.5 m23.6 j26.3 end",
	"0 m7 1 m5 j9 m12.4 2 flip m28 flip end",
	"1 j3.5 m8.65 0 m6.65 j8.65 d10.2 m15 3 m6.6 j10 m13.1 a m18.4 a m19.7 sync d22.5 d26 j29.8 end",
	"4 m5.6 a m14 5 m11.7 j15.67 a 4 m14 j17 m24.6 2 flip m29 flip end",
	"1 m6.5 wait210 m8 d12 wait180 m14 d17.9 wait180 end",
	"0 m5 j8.8 m9.6 j12.7 m13.6 j16.7 m17.6 j20.7 m21.6 j24.7 m25.6 j28 end",
	"0 m6.4 j9.8 m11.5 j15 m17 j20.4 m24.4 j27.7 m30.4 j33.8 m36 j39.6 m42.5 d47.1 m50.35 j53 m54.6 j58.6 end",
	"0 m9 j12.7 m15.5 j19.1 m21 j24.8 m27 j30.2 m32.2 j35 m36.1 j38.7 m39.6 j42.8 m44 j47.1 m49.5 j53 m54.1 j57.8 m59.5 j62.5 end",
	"0 m6.4 d9 m10.7 j14.6 m16.1 j20 m22.5 d25 m26.25 j30 m31.6 d35.6 m38.6 j42.1 m44.4 d46.5 m48.8 d53.5 m55.5 d60.7 m62.6 j66 end",
	"0 m7.5 d13.3 m18.15 b27.2 m32.6 d35.5 m36.7 j39.6 d40.6 m42 m45.4 j49.2 m50.4 j53.5 m56 d62.2 end",
	"1 m9.45 0 m7.35 j11.55 m20 d22.6 m25 1 m20 j23.4 j26.7 m29.6 d33 m38.5 d42.5 m44.45 d48.1 m50 j54.35 m57 d60.6 m62 j65.9 end",
	"1 m6.5 0 m4.5 j6.5 1 m17.4 0 d19.2 m21 j24.2 m25.3 j28.5 m29.7 j33.2 m35.6 j39 m41.6 j44.6 m46.5 j50 m52.25 d56.9 m58.55 j62 end",
	"1 j3.6 m6 0 m4.1 j8 m10 j12.45 m14.1 j17.45 m19.75 j23 1 m30.1 m33.55 d37.2 m39.55 d43 m45.35 j49 m50.9 d56 m58.5 d62.6 m64.8 j68.8 end",
	"2 m5 flip m16.5 flip m22 flip m33.8 flip m40 flip m52.1 flip m54.9 flip m64 flip end",
	"2 flip m21 0 m11.45 j15 m17.3 j21 m23.1 j26.5 m29.5 d32.75 m34.6 j38 m39.5 j43.5 m45 d47.9 m52.9 d56.9 m59.2 d64.3 end",
	"3 m5 a m9.4 a m13.5 j16.8 m19.3 j22.8 m24.4 j27.6 a m32.4 a m34.5 j38 m39.6 d43 m44.4 j47.5 m49 d51 m56.5 j60 end",
	"3 m8.7 j10.4 m11.5 j14.4 0 m10 m17.4 m24.4 j27 m29.6 d33 m35.6 j39 d42 m45.5 j49 m52.4 j56 m60 d65 end",
	"3 m6.5 j10.8 m12.5 j16 m21.4 d17.1 m18.8 j22 m24.5 d28.4 m29.6 d33.6 m35.5 j39 m47 m49.6 d53 m54.6 j58 m59.5 j63 end",
	"3 m3.1 a m13.3 a m15.5 j19 m22.6 j25.5 a m35.5 a m37.5 j41 m43.6 j47.15 m49.6 d53.4 a m61.5 a m63.4 d67.1 m68.6 j71.6 end",
	"2 flip m13 3 m20.3 a m27.9 a m29.6 d33.4 m35.1 d39 m43.5 j46.9 m48.6 j51 j53.7 m55.6 d60.5 m61.6 j64.8 end",
	"3 m6.1 d9 m10.5 d14.2 m20.5 a wait38 a m25.4 d29.6 m31.55 d35.9 m38.2 d42 m47 a wait39 a m56.5 d60 m61.2 j64.4 end",
	"1 m9.35 3 m7.3 j9.35 d11.35 m17.6 d21 m22.95 d27 m31.5 j34.5 a m44 a m45.55 d49 m50.8 d54.6 m56.3 j59.4 m61.6 j65 end",
	"3 m7 a 0 m13.5 d17.5 m19.55 j23 m26.6 j30 m32.4 d36 m38.4 d39.5 m43.5 d47 m51.9 j54.7 m55.9 j58 m61 d66 m67.6 d72 end",
	"3 m7.25 2 m4 flip m8.8 flip m22 flip m38.3 flip m45 flip m58 flip m65 flip m73.8 flip end",
	"2 m3 flip m19.7 3 m10.8 a m15 a m22.5 d26 m28.2 j31.7 m33.8 j37 m38.4 a m44.9 a m47.55 d51 m53.4 d57.2 m59.3 d63 m64.6 j68 m69.6 j73 end",
	"1 m11.3 0 m7.55 2 flip m9.45 flip 1 m14.5 d18 m20.2 d24 m26.5 d30.1 m34.5 d39.2 m41.3 d45 m49.1 m55.4 d59.8 m61.7 d65.7 end",
	"3 m2.7 a m15.25 a 0 m13 j16.5 m18.55 d22.8 m24.9 d28 m29.4 d31 m32.8 d37 m38.4 j42.5 m48.8 m53.55 d57 m58.6 d62 m63.6 d67 m69.4 j73 m74.5 d79 end",
	"1 m6.5 3 m5.5 j8.1 m19.8 a m28.2 0 m5.5 j8.1 m17.6 d20 m21.6 d24.7 m26.2 d29.7 j32 m36.55 d41 m42.6 d47.2 m52.5 d56.4 m58.5 d63.4 m64.55 d68.4 m70.6 j74 m76.5 d81 end",
	"1 m9 0 m7 j9 d11 m13 j17.4 m19.3 d22.3 m23.45 d26.7 d31 m33.4 d38 m39.35 d44 m46.2 d52 m54.35 d58.6 m59.4 d63.5 m64.4 d68.7 end",
	"2 m5 a m20 4 m19.15 2 a wait72 4 d22.1 m25.8 m27.5 a m39.4 a d43.5 m46 d50.5 m52.4 d56 m57.9 d61.6 m62.45 d65.9 end",
	"5 m7.6 a 3 m5.6 j9.1 m17.5 a m27.5 a m31.4 d35.9 m37.1 d41.3 m43.4 d47.8 d53.2 m55.2 d59.5 m61.45 d65.7 m67.4 d71.4 end",
	"4 m6.6 a m8.3 5 m6.7 j10.3 m17.7 a 0 m6.6 j10.4 m15.8 j19.1 m28.6 d30 m32.7 d38.6 m40.5 d44.6 m46.45 d51 d54.6 m56.45 d61 m62.4 d66 m67.35 d72.1 end",
	"5 m6.7 a 4 m5 j8.4 m17.2 1 m4.9 j8.3 m15.1 j18.7 d21.5 m23.5 d28 m29.4 d32.7 m33.8 d37.6 m40.4 d45 m47.4 d52 m53.4 d58 m59.4 d63.8 end",
	"3 j3.8 m8.2 a m11.85 4 m9.1 a m9.55 j13.4 m30.4 d34.3 m35.4 a j39 m42.2 d45.6 m47.4 d52.8 m55.4 d59.8 m62.4 a j66.3 m69.1 d72.6 end",
	"5 m7.2 a early_swing m17.35 m15.9 m17.35 d21 m22.4 d27 m32.2 a early_swing m42.25 m41 m42.25 d46.6 m48.4 d53 m54.25 d59.5 m60.4 d65.3 end",
	"5 m7.2 a swing m16.2 0 m14 j18.1 d20.8 m22 d26.4 m27.4 d31 m34.3 d39 m40.4 d44.5 m46.4 d50.6 m52.45 d58.3 end",
	"5 m6 a wait135 1 j3.5 m4.4 j7.5 d11.8 m13.4 d17.7 m23 0 m4.4 j7.5 d11.8 m13.4 d17.7 m21.2 j23 d24.5 m25.7 d30.1 m31.7 d33 m34 d37.5 m39.4 d44 m46.4 d50 m53.4 d58.3 d63.2 m66.4 d71 m72.45 d76.8 end",
	"5 m5 a wait108 3 m3.3 j6.45 d11.1 m12.5 d17.1 m19 a m26.9 a m30.4 d34.9 m36.1 d40 m46 a wait36 a m46 m51.4 d55.7 m57.4 d62 m63.4 d67.2 end",
	"0 m6.7 b13 5 m6.82 j9.45 d14.8 m21.4 a wait104 a d26.1 m27.4 d31.5 m33.4 d37.8 m43.2 a early_swing m53.1 d57.3 m58.45 d63 m64.4 d69 m70.4 d74.8 end",
	"0 m8.45 wait74 m11.5 d15.4 m17.4 d22 m23.55 d29.7 m32.3 d36.5 m39.4 d43 m44.45 d47.6 m50.2 wait75 m52.45 d56.4 m58.3 d64.5 m67.35 d72.8 m74.4 d80.1 end",
	"0 m9.8 1 m8.1 2 m6.4 flip m25 flip m30 flip m40 flip m44 flip m55.5 flip m58.6 flip m70.6 flip end",
	"0 m5.9 d8.6 m10 d14.1 m15.7 d18.6 m20.5 j22.8 1 m20.6 j24.6 m34 d36.8 m43.55 d47 m48.6 j52.9 m54.45 j57.3 d61 m62 d65.5 m67.6 j70.8 end",
	"0 m6.6 j10.5 m12.5 d15 m16.4 j19.7 m18.9 d15.3 m16.7 d20 m21 d23.5 m25 j29 m31.6 j35.45 m37.6 d41 d44.6 j48 m50.6 j55 m56.7 m55 m57 d61 m63.2 j66.7 end",
	"0 m10 m11.65 m15 m15.8 j19 m19.8 j21.35 m28 d30 m31.4 d36.4 m37.6 j40.5 m44.2 j48 m50.1 d54.8 m57 d63.2 m65.3 j68.9 m70.5 d74.9 end",
	"1 m8.7 0 m6.8 j8.7 d11.3 m14 j16.9 m17.8 j21.3 m23.5 d27.5 m29.1 m35.6 j39 m40.45 d44.8 m46.7 j50.3 m52 j55.6 m57.5 m60.25 d64 m65.6 d71 end",
	"1 m9.5 h 0 m7.5 j9.5 m13.1 j16.9 m18.9 d23.1 m25.4 d29.15 m30.6 d33.6 m35.25 d39.8 m43.3 m49.15 d54.8 m57.7 d62.4 m64.25 j67.7 m71.4 d75.5 end",
	"0 m8 1 m6 j8 d12 m18 h 0 m16 j18 m19.5 m21.5 j24.5 m25.3 j29 m30.8 j34.8 m35.5 j37.6 d42.4 m44.3 j48 m50.95 d55.3 m58.4 d63.5 m65.1 d69.8 end",
	"1 m8.95 0 m7 j8.95 d10.95 m12.7 d14.6 m15 sync d18.45 d23.15 d28.1 d32.2 m36.2 m38.6 d43.7 m45.6 d49.7 m51.7 d56.2 m60 sync d63.7 d68.45 d73.3 end",
	"2 flip m28 flip m30.4 0 m8.4 j11.1 m12.7 j16.55 m18.2 j22 m24.1 d28.6 j32.5 m35.5 sync d39 d44 d49 m52.5 d56.1 m59.3 m61.75 j65.3 m66.4 j69.5 m70.7 j72.1 d77 end",
	"2 flip m10 0 m7.8 2 m20 0 m28 m29.5 d33.9 m35.5 d41.8 m45.55 d50.7 m53 d57 m59.6 j63.8 m65.6 d69.8 d71.3 m72.4 j75.7 m76.8 j80.35 m81.4 j84.3 end",
	"2 flip m7.2 flip m9.7 1 j3.6 m7.9 d12.5 m14 0 m7.3 d12.1 j14 1 m32 0 d33.9 m35.4 j39 m41.2 j45 m46.4 j50.3 m50.6 d56 m57.7 d63 m64.7 d70 m72.8 d78 m80.5 d85.1 end",
	"2 flip m11 1 j3.5 m8.1 0 m6.3 d10.4 m13.2 d15.5 m16.9 j19.9 1 m17.8 j21.5 m35 h 0 m33 j35 m36.25 m38 j41.6 m42.8 j45.6 m47 j49.3 m51.2 d56.2 m58.9 d64.2 m67.18 m64.2 m67.18 sync d71 d76.3 d82 m84.3 d89.4 end",
	"4 m6.7 a m17.55 a d21.1 m27.6 d31 m34.5 a j37.7 m44.5 j48.4 m50.5 a d54 m60.55 d64.5 m66.6 j70.1 end",
	"4 m7.6 a d10.5 m11.8 a d15.45 m25 m29.5 j33.8 m35.65 j39 m44 m40.25 m45 j48.35 m52.55 d56.6 m69.4 m70.5 j74 end",
	"3 m7 a m10.1 4 m7.35 a m15.65 a m27.6 d31.65 m33.5 d37.7 d40 m44.6 j48.45 m51.55 j55.5 m57.5 j60 m64.8 end",
	"4 m8.6 a m18 0 m16.5 j19.8 d21.4 d25 4 m28.25 m41.5 d45.8 m48.5 d52.6 m55.9 j59.4 m61.4 m62.75 j66 m71.5 d76 end",
	"4 m4 d6.45 d10.15 m12.3 3 m7.2 a m12.3 4 a m17.5 m20.55 d24.6 m27.5 d31.7 m33.9 j37.8 m44.6 a m56.7 d61 m64.6 j68.25 m70.5 j74 end",
	"2 flip m9.6 4 m9.6 3 m8.1 j11.6 m24.55 a m34.1 a m40.5 d44.35 m47.5 d52.2 m53.65 j57 m60.5 j64 m68.6 d72.5 m73.6 j77 end",
	"4 m7 d10.8 m12.6 d17 m18.95 a m30.5 j34.5 m37.5 j41.25 m44.5 a m56 m61.05 d64.5 m70.55 d74.45 m76.5 j80.7 end",
	"1 m9.25 4 m7.5 j9.25 d10.85 m12.4 3 m7.4 j11.6 m24.65 a m37.2 a m39.5 d43.3 m46.5 d51 m53 j56.4 m62.5 d66.35 m68.6 j72 end",
	"0 m9.65 4 m7.25 0 m15.5 d19.6 d21.45 j24.65 m26.2 4 m15.45 d19.3 m24.2 j27.9 m42 d46.5 m48.6 j52.45 m54.6 a m65.5 d69.6 m71.6 j75.5 end",
	"3 m5 a m14 a 4 m12 d15.75 a m30.7 3 m28.35 a m33.9 4 a j34.65 m38.55 d42.4 m45.55 d50 m56.05 j59.65 m63 j66.4 m68.6 a m80.55 d84.65 end",
	"2 m5.6 a m32.4 4 m20 m28.4 2 a wait65 4 m30.3 j34.5 m40.5 a m51.55 d55.6 m57.5 d62.1 m65.6 j69.55 m71.5 j75.45 end",
	"3 m5.7 a m8.9 4 m6 a m8.9 j12 m14.55 a m25.75 0 m20.1 d22.75 d26.45 m27.75 d31.25 m33.85 m37.6 d41.6 d44 j47.55 m49.55 d54 m56.5 d61 m66.5 d70 m76.45 d81.5 m83.5 d88 end",
	"1 m9 0 m7 j9 d11.5 m14 d16.8 m17.5 d22 m24.25 d29 m30.5 d35.5 m38.6 d43 m44.4 d48.5 m50.25 d56 m58.45 d63.55 m67.4 d72.5 m73.5 d78.2 end",
	"2 flip m9.65 0 m6.5 2 m21 flip m28 flip m46 flip m58 flip m71 flip end",
	"3 m6.45 d10.5 m16 d11.7 d17.2 m18.4 d23 m25.3 d29 m30.45 d34.7 m36 a m44.5 a m48.5 d53 m54.3 d58.7 m63 a wait40 a m65.5 d68.9 end",
	"2 flip m5 1 m9 0 m7 j9 d10.6 m11.6 d15 m35.4 d40 m42.3 d47 m49.45 d54 m56.4 d62 m63.5 d66.1 d70 m71.45 d76.6 end",
	"0 m6.7 b13 5 m6.65 j9.6 d15 m18.7 4 m11.4 d15.7 m16.8 d20.1 m33.5 a m40.3 d44.3 m47.5 d52 m54.35 d59 m61.4 sync d65.25 d69.4 m71.3 d75.7 end",
	"5 m5.4 a wait120 4 m3.7 j6.65 d11.4 m12.55 d16.5 m22.6 a m26.7 5 a m6.5 d11 m12.4 d16.5 m24.6 j28.5 m36.2 a swing m46.1 d45.5 m47.36 d51.7 m53.35 d58 m59.3 d63.5 m65.4 d70.3 m71.45 d76 end",
	"1 m9.5 h 0 m7.5 j9.5 m10.9 m14.7 m17.55 d22 m23.4 d28 m29.45 d35 m36.45 d40.3 m42.2 wait75 m46 d50.1 m51.4 d56 m57.55 d63 m64.4 d67.1 d71.55 m73.45 d78.5 m79.45 d84.5 end",
	"3 m6.5 a m10.6 4 m7.6 a m8.7 j12.7 m16.6 a m23.6 d27.8 m29.45 d34.1 m36.4 d41 m42.5 d47 m50.6 a j54 m57 d60.3 m61.4 d65.5 m66.4 d70.4 end",
	"2 flip m13 3 m22.5 a m32 a 0 m30 j34 m36.45 d41 m43.4 d47.5 m49.1 d53.3 m55.4 d60 m62.4 sync d66.15 d71.1 m74.5 d79.3 end",
	"3 m6.35 d11 m12.4 d17 m22.45 a wait40 a m26 m31.45 d36 m38.4 d42.8 m44.4 d49.1 m57.5 a wait42 m68 a m69.4 d73.8 m75.5 d79.6 m81.35 d85.65 end",
	"0 m22 m25 d30 m32 j37 m55 m57 d62 m63.4 d69 end",
	"1 m6 0 m4.7 j8 m27 m29.4 d34 m36 d42 m44 d49 m67 m69 d74 m75.5 d80 end",
	"3 m4 a m13 a m30 m32 a m37 a m38.5 d43 a m47 a d52 m69 a m76 a end",
	"2 m5 flip m10 0 m29 m33 d38 m40 d45 m49 d55 m59.5 d64.6 m66 d71 end",
	"4 m6.5 a m15 m33 m36.5 a m46 m65 end",
	"5 m6.7 a 0 m5 j8.4 m19 m40 m43 d49 m52 d58 m60.5 d65 m66.5 d72 m75.6 d81 end"
]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	g = load("res://scenes/Main.tscn").instantiate()
	g.save_path = path
	root.add_child(g)
	g.play()
	var args := OS.get_cmdline_user_args()
	var bad := 0
	var continuous := args.is_empty()
	var resets := 0
	if continuous:
		for i in Main.itinerary():
			args.append(str(i+1))
	for arg in args:
		var n := arg.to_int()-1
		if not continuous or g.index != n or failed:
			if g.overlay.screen=="ending": g.overlay.open("play")
			g.controls.clear()
			g.enter(n,false)
			if continuous:
				resets += 1
		failed = false
		expected = n
		start = g.section.position.x
		await frames(14)
		for token in ROUTES[n].split(" "):
			if not failed:
				if verbose: print("ACTION ",token," lights=",g.devices.lights)
				await step(token)
			if failed:
				print("FAIL ",n+1," at ",token," x=",snappedf(actor.position.x-start,0.01)," y=",snappedf(actor.position.y,0.01)," id=",actor.index," circuits=",g.section.circuits)
				break
		if not failed and g.chapter.active:
			g.controls.clear()
			start = g.section.position.x
			await frames(18)
			for key in PATHS[g.chapter.stage].split(" "):
				if key=="gate":
					g.controls.axis=1
					for t in 300:
						await frames(1)
						if failed or not g.chapter.active: break
					g.controls.axis=0
					failed = failed or g.chapter.active
				elif key=="forward":
					g.controls.axis=1
					for t in 60:
						await frames(1)
						if g.chapter.folded: break
					g.controls.axis=0
				else: await step(key)
				if failed:
					print("FAIL fold ",n," ",key)
					break
		if not failed and (g.index==Main.following(n) or (n==33 and g.overlay.screen=="ending")):
			print("PASS ",n+1," frame ",tick)
		else:
			bad+=1
		g.controls.clear()
	g.queue_free()
	await process_frame
	for ext in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+ext):
			DirAccess.remove_absolute(path+ext)
	print("ROUTE ",args.size()," strips, ",bad," failed, ",resets," forced restarts")
	quit(1 if bad or resets else 0)

func frames(count: int) -> void:
	for n in count:
		await physics_frame
		tick+=1
		if verbose and tick%10==0:
			print(tick, " x%.2f y%.2f v%.1f "%[actor.position.x-start,actor.position.y,actor.velocity.y],actor.is_on_floor(),g.section.circuits)
		if actor and actor.dying:
			failed = true
			return

func button(key: String) -> void:
	g.controls.press(key,key)
	await frames(1)
	g.controls.release(key)

func step(token: String) -> void:
	if token.is_valid_int():
		for i in g.players.size():
			if g.players[i].index == token.to_int():
				await button("slot"+token)
				return
		failed = true
	elif token.begins_with("wait"):
		await frames(token.trim_prefix("wait").to_int())
	elif token == "sync":
		for i in 245:
			if absf(fposmod(g.clock,4.0)-0.43)<0.012:
				break
			await frames(1)
	elif token == "flip":
		await button("jump")
		await frames(65)
	elif token == "jump":
		g.controls.press("jump","jump")
		await frames(21)
		g.controls.release("jump")
	elif token=="a":
		await button("skill")
	elif token=="h":
		g.controls.press("skill","skill")
		await frames(66)
		g.controls.release("skill")
	elif token in ["swing","early_swing"]:
		g.controls.axis=1
		await frames(102)
		await button("skill")
		await frames(26 if token=="early_swing" else 46)
		g.controls.axis=0
	elif token=="end":
		g.controls.axis=1
		for t in 600:
			await frames(1)
			if g.chapter.active or g.index!=expected or g.overlay.screen in ["ending","expedition"] or failed:
				break
		g.controls.axis=0
		if not g.chapter.active and g.index==expected and g.overlay.screen not in ["ending","expedition"]:
			failed = true
	else:
		var dest := token.substr(1).to_float()
		var leap := token[0] in ["j","d","b","r"]
		if leap:
			g.controls.press("jump","jump")
		var done := false
		for k in 620:
			if k==(30 if token[0] in ["d","b","r"] else 22):
				g.controls.release("jump")
			if k==31 and token[0] in ["d","b","r"]:
				g.controls.press("jump","jump")
			if k==49 and token[0]=="b":
				await button("skill")
			if k==57:
				g.controls.release("jump")
			var delta := start+dest-actor.position.x
			var brake := actor.velocity.x * (0.095 if actor.is_on_floor() else 0.16)
			g.controls.axis=clampf((delta-brake)*4,-1,1)
			# Chain the next jump on first contact with a moving platform.
			if token[0]=="r" and k>50 and actor.is_on_floor() and absf(delta)<1.4:
				done = true
				break
			if absf(delta)<0.104 and absf(actor.velocity.x)<0.61 and (k>20 or not leap) and actor.is_on_floor() and absf(actor.velocity.y)<0.05:
				done = true
				break
			await frames(1)
			if failed:
				break
		g.controls.axis=0
		g.controls.release("jump")
		if not done:
			failed = true
		await frames(5)
