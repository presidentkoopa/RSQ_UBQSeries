"""The red mark, lifted off the old front picture: where the brush went, as a mask. 1000 px are 72.8 cm there and the disc's middle is at 502, 487."""
import cv2, numpy as np
a = cv2.imread('../old_pictures/shieldsaw_HD.png').astype(np.float32); b, g, r = a[..., 0], a[..., 1], a[..., 2]
m = np.clip((r - 1.35 * g - 8) / 40, 0, 1); y, x = np.mgrid[:1000, :1000]; m[np.hypot(x - 502, y - 487) > 150] = 0
m = cv2.resize(cv2.GaussianBlur(m, (0, 0), 1.0), (2048, 2048), interpolation=cv2.INTER_CUBIC); m = np.clip((cv2.GaussianBlur(m, (0, 0), 2.2) - .30) / .28, 0, 1)
cv2.imwrite('mark_1.png', (np.dstack([m] * 3) * 255).astype(np.uint8)); print('painted', round(float(m.mean()) * 100, 2), '%')
