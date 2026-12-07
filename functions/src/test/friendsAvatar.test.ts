import { test } from "node:test";
import assert from "node:assert/strict";
import { HttpsError } from "firebase-functions/v2/https";
import {
  AVATAR_MIN_SIDE, AVATAR_SIDE, MAX_AVATAR_BYTES, avatarPath, avatarPathOf, isAvatarId, readAvatarPhoto,
} from "../friendsAvatarRules.js";
import { AVATARS_PER_DAY, DAILY_LIMIT, counted, counterAfter, newId } from "../friendsPhotosRules.js";
import { Reason } from "../reasons.js";
import { fakeJpeg } from "./jpegFixture.js";

const code = (fn: () => unknown) => {
  try { fn(); } catch (e) { return e instanceof HttpsError ? `${e.code}:${e.message}` : String(e); }
  return "ok";
};

test("readAvatarPhoto: a square JPEG of 64-512 px, metadata stripped", () => {
  const photo = readAvatarPhoto(fakeJpeg(512, 512).toString("base64"));
  assert.equal(photo.side, 512);
  const s = photo.jpeg.toString("latin1");
  for (const gone of ["Exif", "GPS", "MPF", "IPTC", "a comment", "APPENDED"]) assert.ok(!s.includes(gone), gone);
  assert.ok(s.includes("JFIF"));
  assert.equal(readAvatarPhoto(`data:image/jpeg;base64,${fakeJpeg(AVATAR_MIN_SIDE, AVATAR_MIN_SIDE).toString("base64")}`).side, 64);
  assert.equal(readAvatarPhoto(fakeJpeg(300, 300, false).toString("base64")).side, 300);
});

test("readAvatarPhoto refuses what the app never sends", () => {
  assert.equal(code(() => readAvatarPhoto(undefined)), "invalid-argument:image missing");
  assert.equal(code(() => readAvatarPhoto("")), "invalid-argument:image missing");
  assert.equal(code(() => readAvatarPhoto(fakeJpeg(512, 400).toString("base64"))), "invalid-argument:image must be square");
  assert.equal(code(() => readAvatarPhoto(fakeJpeg(AVATAR_SIDE + 1, AVATAR_SIDE + 1).toString("base64"))), "invalid-argument:image size invalid");
  assert.equal(code(() => readAvatarPhoto(fakeJpeg(1080, 1080).toString("base64"))), "invalid-argument:image size invalid");
  assert.equal(code(() => readAvatarPhoto(fakeJpeg(32, 32).toString("base64"))), "invalid-argument:image size invalid");
  const png = Buffer.concat([Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]), Buffer.alloc(200)]);
  assert.equal(code(() => readAvatarPhoto(png.toString("base64"))), "invalid-argument:image must be JPEG");
  const broken = Buffer.concat([Buffer.from([0xff, 0xd8]), Buffer.alloc(200, 7)]);
  assert.equal(code(() => readAvatarPhoto(broken.toString("base64"))), "invalid-argument:image invalid");
  assert.equal(code(() => readAvatarPhoto(Buffer.alloc(MAX_AVATAR_BYTES + 3_000, 0xff).toString("base64"))), "invalid-argument:image too large");
  assert.equal(code(() => readAvatarPhoto(42)), "invalid-argument:image missing");
});

test("ids and paths: one random id per photo, the path is its version", () => {
  const id = newId();
  assert.ok(isAvatarId(id));
  assert.equal(avatarPath(id), `friendAvatars/${id}.jpg`);
  assert.equal(avatarPathOf(id), `friendAvatars/${id}.jpg`);
  for (const bad of [undefined, null, "", "abc", id.toUpperCase(), `${id}0`, "../friendPhotos/x", 7]) {
    assert.equal(isAvatarId(bad), false, String(bad));
    assert.equal(avatarPathOf(bad), null, String(bad));
  }
});

test("the daily profile photo counter sits beside the photo ones", () => {
  assert.equal(AVATARS_PER_DAY, 10);
  assert.equal(DAILY_LIMIT.avatars, 10);
  assert.equal(counted({ day: "2026-12-05", posts: 3, avatars: 4 }, "avatars", "2026-12-05"), 4);
  assert.equal(counted({ day: "2026-12-04", avatars: 10 }, "avatars", "2026-12-05"), 0);
  assert.deepEqual(counterAfter({ day: "2026-12-05", posts: 2, avatars: 9 }, "avatars", "2026-12-05"),
    { day: "2026-12-05", posts: 2, comments: 0, reactions: 0, avatars: 10 });
  assert.deepEqual(counterAfter({ day: "2026-12-05", posts: 2 }, "posts", "2026-12-05"),
    { day: "2026-12-05", posts: 3, comments: 0, reactions: 0, avatars: 0 });
});

test("the reasons the app handles", () => {
  assert.equal(Reason.avatarRejected, "friends-avatar-not-allowed");
  assert.equal(Reason.avatarLimit, "friends-avatar-limit");
});
