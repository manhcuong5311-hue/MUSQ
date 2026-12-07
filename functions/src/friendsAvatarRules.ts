/**
 * MUSQ Friends profile photos (owner 2026-12-05: "Phần bạn bè chưa để ảnh cá
 * nhân được, thêm phần để avt riêng"): the pure rules (no Firestore) for the
 * photo the app sends, plus its ids and paths. See friendsAvatar.ts for the
 * layout, the callables and who may read a photo.
 */
import { HttpsError } from "firebase-functions/v2/https";
import { image, imageSize } from "./input.js";
import { stripJpegMetadata } from "./friendsPhotosRules.js";

/** The side the app sends: a centred square crop of the picked photo. */
export const AVATAR_SIDE = 512;
/** The smallest side taken. */
export const AVATAR_MIN_SIDE = 64;
/** A 512 px JPEG at 0.8 is about 40-150 KB; this leaves room, at about a
 *  byte a pixel like the check-in photo's 1.5 MB for ≤ 1080 × 1350. */
export const MAX_AVATAR_BYTES = 300_000;
/** How long a pending upload's record waits for its call to finish it
 *  before friendsPhotoSweep deletes it with its file (calls end in 60 s). */
export const AVATAR_PENDING_MS = 15 * 60_000;

/** A profile photo's id: 128 random bits as 32 hex (friendsPhotosRules
 *  newId), new for every photo, so the path is also the photo's version. */
export function isAvatarId(value: unknown): value is string {
  return typeof value === "string" && /^[0-9a-f]{32}$/.test(value);
}

/** The photo's object in Cloud Storage. */
export function avatarPath(id: string): string {
  return `friendAvatars/${id}.jpg`;
}

/** The path the app gets for a profile's photo id; null when there's none. */
export function avatarPathOf(id: unknown): string | null {
  return isAvatarId(id) ? avatarPath(id) : null;
}

export interface AvatarPhoto { jpeg: Buffer; side: number }

/** The photo as sent: a base64 JPEG ≤ 300 KB, square, 64-512 px, with every
 *  metadata segment stripped again (the app already re-encodes it). */
export function readAvatarPhoto(value: unknown): AvatarPhoto {
  const raw = image(value, MAX_AVATAR_BYTES);
  if (raw[0] !== 0xff) throw new HttpsError("invalid-argument", "image must be JPEG");
  const jpeg = stripJpegMetadata(raw);
  const size = jpeg ? imageSize(jpeg) : undefined;
  if (!jpeg || !size) throw new HttpsError("invalid-argument", "image invalid");
  if (size.width !== size.height) throw new HttpsError("invalid-argument", "image must be square");
  if (size.width > AVATAR_SIDE || size.width < AVATAR_MIN_SIDE) throw new HttpsError("invalid-argument", "image size invalid");
  return { jpeg, side: size.width };
}
