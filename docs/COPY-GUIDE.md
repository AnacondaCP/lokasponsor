# Copy Guide

## Voice
Friendly, clear and professional; not exaggerated. Prefer active sentences of 20 words or fewer. Use “kamu” in product UI and “Anda” in formal documents, legal copy and formal email. Buttons begin with an action verb. Errors do not blame the user. Avoid unnecessary jargon.

## Localization
- Indonesian (`id`) is the primary locale; prepare an English (`en`) skeleton.
- UI strings live in `src/config/i18n/id.ts`; no hardcoded user-facing JSX strings.
- Formatting uses `Asia/Jakarta`, Indonesian date conventions and IDR.
- Currency example: `Rp 1.500.000`; date: `7 Desember 2026`; compact values: `1,2 jt` / `15 rb`; percentage: `12,5%`.

## Core brand copy
- Tagline: “Sponsor lokal, deal nyata.”
- Hero: “Buat proposal sponsorship profesional, temukan brand yang cocok, dan pantau setiap pitch sampai deal, semua di satu tempat.”
- Primary CTA: “Coba Gratis”
- Secondary CTA: “Lihat Cara Kerja”

## Product flow
1. Isi data.
2. Generate proposal.
3. Kirim dan pantau.

## Empty states
- “Belum ada proposal. Buat yang pertama dalam beberapa menit.”
- “Belum ada pitch terkirim. Pilih brand yang cocok dan mulai.”
- “Pipeline masih kosong. Pitch yang kamu kirim akan muncul di sini.”
- “Belum ada tugas. Nikmati harimu.”
- “Belum ada brand. Impor daftar atau jelajahi database kami.”

## Error and validation copy
- “Ada yang belum beres. Coba lagi sebentar.”
- “Koneksi terputus. Perubahanmu aman dan akan disimpan saat online lagi.”
- “Kamu belum punya akses ke halaman ini.”
- “Batas paket tercapai. Upgrade untuk lanjut membuat proposal.”
- “Link ini sudah tidak berlaku.”
- “Terlalu banyak percobaan. Coba lagi dalam {n} detik.”
- “Ada perubahan dari {nama} saat kamu mengedit. Pilih versi yang dipakai.”
- “Email belum valid.”
- “Password minimal 10 karakter, kombinasi huruf dan angka.”
- “Nilai harus lebih dari Rp 0.”
- “Pilih minimal satu niche.”

## Toast and confirmation copy
- “Proposal tersimpan.”
- “Pitch terkirim ke {brand}.”
- “Link disalin.”
- “Dipindahkan ke Trash. [Urungkan]”
- “Dokumen siap diunduh.”
- Confirmation: “Hapus proposal ini?”
- Detail: “Proposal dipindahkan ke Trash dan dihapus permanen setelah 30 hari.”
- Actions: “Hapus” / “Batal”.

## Onboarding steps
“Lengkapi profil organisasimu” → “Buat proposal pertama” → “Pilih brand yang cocok” → “Kirim pitch pertama” → “Undang timmu”. Each step includes one explanatory sentence and an honest time estimate.

## Pitch status labels
Draft, Terkirim, Dibuka, Negosiasi, Deal, Ditolak.

## Transactional email requirements
React Email; subject at most 60 characters; preheader; one primary CTA; legal footer and opt-out; include a plain-text version. Templates: verification, reset password, team invitation, pitch (three tones), follow-up (H+3/H+7), payment + invoice, renewal reminders (H-7/H-3/H-1), plan expiry, deal-room notifications, weekly digest, data export ready and account deletion scheduled.

## Legal and trust copy
Terms, Privacy, Cookies and Refund pages are drafts requiring qualified legal review. Do not claim certification or guaranteed ROI. Explain ROI assumptions and estimates in generated documents.

## Copy quality checks
Scan UI, email and generated documents for Lorem ipsum, unresolved interpolation tokens, placeholder copy and inconsistent product naming. Sample brands must be explicitly labeled `[SAMPLE]`.
