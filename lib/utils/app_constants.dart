class AppConstants {
  AppConstants._();

  static const String appName = 'Việt Du Ký';
  static const String appVersion = 'v2.4.0 Live';
  static const String dbName = 'viet_du_ky_booking.db';
  static const int dbVersion = 2;

  // Spacing Tokens (Tailwind Config)
  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double gutterSm = 12.0;
  static const double spaceMd = 16.0;
  static const double gutter = 16.0;
  static const double marginSm = 16.0;
  static const double margin = 20.0;
  static const double spaceLg = 20.0;
  static const double marginLg = 24.0;
  static const double spaceXl = 28.0;
  static const double space2xl = 40.0;

  // Border Radius Tokens
  static const double radiusDefault = 16.0;
  static const double radiusLg = 32.0;
  static const double radiusXl = 48.0;
  static const double radiusFull = 9999.0;

  // Shared Preferences Keys
  static const String prefLoggedUserId = 'logged_user_id';
  static const String prefRememberMe = 'remember_me';
  static const String prefRecentSearches = 'recent_searches';
  static const String prefReviewDraft = 'review_draft_text';
  static const String prefTwoFactorEnabled = 'admin_2fa_enabled';
  static const String prefLastBackupTime = 'admin_last_backup_time';

  // Original Google Stitch Image URLs
  static const String logoUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBc9yg7CfVziKbAu1RQYncvdXJQ2maL_FFrIRRAkPRp4btrjhDqioB9szv_wEC_ItTG5rnaSsa3DDbuNHG4u1OCIBd5IdumknlcFDHNxv9AAHUZwzZgb2sFtxGLM6_fzj4jwHkzG7mRolQ6epvYSd06RBIzEwA3znS3iR_Mx-ZODkLZ1O9GqaPXdAhlRq4MERXfl05dWD0T1HU97cmOCFFlnKq2SvylLjwDKxiJRu2TrIXCbb-PVGfQyQ';
  static const String defaultAvatarUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuADKfi079swPSnzHoSM7EQqag2p0t_M8MIx-QtJvrIlm4akHDjeO-sTBbMjNFJu2Mphcy4TXaryc2SdP60GgKzUOKbaRO-RIZ-qkcTEcJWwdoA96dv_vKb7WZmXigUomuqu4ihPpGdUbkormvZs5B0klwybhKer7d1PWcZFTBl0VFP3B-HmDQbEWXZ-nQ7_19YHQpkJGaSgiUfykRArYnuFoW0MT8IlnibUy4-Acp1_n5oZS5OT68xzag';
  static const String profileMainAvatarUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCNL9SnQZKW5KDEgsGhrjuOBx4IwwxL9qRy9uI3GzEoA6SFcaLg-rgvG-FeEWXJFi4j-1Hq6c-foNDyhlSTfhHnEpo6tC04uHBYbz3h2KS8PDvrMmAwP2CUQhpCwWqVD15fNvM_K8e8wZiJB4kgNVzeNndS-5bJMUDqlGfblbcOmm1FQTPFcSOBHIAwju1raLEF26HOm9DX2L8K7uMWkDQGG9Hnvu60F2UNAAupVuNC9EjTUqkjRr1-HA';
  static const String adminAvatarUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuB2Vlj6r_32BWpFmXGCAu3KFGHYy7bcN3sEtZn7W4kioxCYwQz0ptdvRi_b2x-WVVb5XRoQvgj2iHCjsaIlh4rvhR2LDqHLpbbX2P31hR73_4m6NhY-x7X_8zioqYq4dHxf-KvsnV43ciDeRsRFOpBVimPilLASMiT9ft8rHH12xlajjhTuHbWXoHgxoGTDWrk_7JokkOVUkrAznMG-7edOmJVgUcZid9lvt4rhFmy1_Gkb2EGbsqLwBQ';
  static const String loginVignetteUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBDShknGA33fI25zaVXCev-pBYjQRw083eVpFNa9b-iY82-zt7wzx6-RZgfF-jqQQEZz4HUkKIb9Vjx1O6_kbxA2LVp-EwhwqwmBE8meMuCFdrFM_DU5F4PAHl3UbsL_qgEShPnpIdKc5EEEAvCNA_h85_Jxx45EpLWIT-YbxNAdCb_4G3ndZh3L9Xgnm8ix70anjsy2fFjceelBU4PU9po6IdO_XU6iCG7ISTZ1iQZjOqu2PYH19EaEA';
  static const String seasonalBannerUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuC7nXwzRHg_5uGqIket_SVmWb9TOv523ZZQqfI652yhN3kRFUK0cNZrAAbrltHAnbqaZFCDpxA0M5IDBE0ug16VumWIrXnnX2upeK5rIHNakgjk0mX1bOU7J-o4_vfn6Jhc_LDYIIG_lXZLuKqU92oqw7iu9BNstRwM7ZVl9-we4M1CvNbdmVcw0gijCkDfYgRZHPEKRSRDj6VPJlfrFCWD0DGXzuw-C9tIbufIlSH7faZMfqBANr5DGg';
  static const String haLongCardUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDru5utyxBG_rxVbwPnkwbvcojo1YyF5cZ26ykzkzS22IM2Yu0Xr8bLD7MRiWYM94EMGnEW-dh1FosF_sBMQJiw5YfBaq2Sg6R6ltZ9Ze76ePi5PZ-VaUZLP3hhNeSTxVvZPdT-hf7-KvO913i0YRW3iEw0TvrVR5VNfpwkjMi974o38o5zLxyjMwL8Bi6fSGArrZ78bEVTMWKPdryUYuEIu9RGSfl6OmJuIEzIhDIAR9UPkfbpQOcmqg';
  static const String haLongHeroUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCLMHiCT5oXIeUfymjzUgQI1ThyMus0XaNDhjGvmDc_UBU9W52TuMA1M9Ph_Do435TsHSY63_ZDx3XYsesqsW2Ut7nvxUdsXPcCRGkRu7KlNXwvNvP7GjlrFHYJLCT-Xy_l2DDpm4sQZ4VnM_wDZ-srhtj3hfpOXhTLSl8JV1vhS04qp0F74ep16FRz6zbnwkaiUgF5yTQWkXNaZlExuUnNZIxhRpVmhXHCf3onV5DWdxA_LCy1f2NY4g';
  static const String haLongThumb1Url =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDo6UOn-mrScV-DwBrNpaJTM5p07fzeTrUKWXLk699rHePkoz5A9U1kTnBkYSbXfU0FT5f3z8rjhKQI3LLSoYDy-jJBEpkQRgvC1e_sdyX-Zabh5im1jos1fHADbP3k2MpJIasLXoveyDJ5eyl3tJYghqyzd4tai9cXPi2ZuRYum_od1Iq2B031FnS_QhG66wLTQi0HJQnYxaijIE-CBreRJpZOL7NAlkkm5Roff9xcNIkFU-jPxDMtzw';
  static const String haLongThumb2Url =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuDUSitnHCaF2gs9mQp9BAN7auOSSv54uU5BTzPCHfqNmFTsRdLt2GftNWfrh23B6mUpeipExDP2TByy7cz2IHiJqJr6mLHW94MOWBg10-nry83xI22pj6L-XOWEWZx-uzvD-L0-DEv8h6saeoR3N9uIv0LnIfznyh-bSwwbgDY-JvTTunIhlVW1zdi47KDzl4IN-Dn4xtmbexV_t98uUDu0z8scdOTNl8ko_44BGEXnRT_DwRN5Mu11Og';
  static const String haLongThumb3Url =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBCNifSJSjkS0eFTvnLI6pzn360Ebmu1-pyj0qpXdNQdK0-n98Od_FxKsjJteKMO9STSK5Z1m0QHyNJ5YAXgVYaVdSmnDHKWOsb6EhUnFPWmuTBrDIJn-LaztV2rqj33gV5PhSuSQ5ODlzftvZ5XBKw23usi1yd77twikOE7YgtGDa6s7D7V6V9MBd-kB087h9JoRav9dhBmL-NmkbS3pLK94gDLHBcA_5aC5LsbHylo8Rc_pzFSSfmTw';
  static const String haLongMapUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBHEG5o4-fpsluw7qiIZtiT2XX-vk9WQVKkeSWiVtvOUYq-OhjlGSqtYBFYQ4U2Vq4ff1vGgvVDSE8ITB1YANfyrVFkMcLEC77bITCTtdoKcbp4PWVTsEW8CHjIg5x3qpvY7DyJS-vVjAFRbqxvZigZ_BgK8NJWicIT95gI6RNxoIiKtH0NFjA-IDf__QYZ-Wzoj0HSyq7k36sU5SyD_XVZvc9bBmHE-Fcs0fQBKqjzb-Yct_LTvcYaWg';
  static const String trangAnCardUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuAgNa8Ah1XCe5OP_JfsJ82cl6qjXjy4bCYeIpkETcv04s0r2hEmMZc9MunpZ90Hyys1p92JkzPdr0KF-dTewuAGTCXFa4gj2W7U6lSwtEVwDVtZvUbJhv3Eqtdlstjo3aI4YJjr3vY5T3Dn32sMCTOW1j34vp1gZbciTNkwJ2F3Wh60i8etvr_b8oOmOBzGsP_UO5vzX25OFI0IDX9Th6-inVPfT41PkGzPfpL3K4aAlwsy8iosl3iFSA';
  static const String fansipanCardUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuBuUeLCKv8E2XPgFNKtggsingUMPxB8-t7ugnHDnrZuGaKGSJaf-97CkmVrK0xeRT56gS5X0vEy0sy33LuzM6xyC8Qr9lP2p56DCf5SMF5c7ZR1KZmzEbPRORFUpQI_4BjdzbI3xCB7QRuoRJl8RGXceJqRv5E-5kZwNOkl1SwbmXDkBqmwB7Z9sI1oYuvgRRJ7OFeTRxdvI67LORLl5XOkrGM5PepIw5niOKC4o1vYlvrC2RaDbc9mSw';
  static const String hoiAnCardUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuA6FFQBrzukGY4aQxOl8XeN2OP3JGHp3CQnMQxx8ucJURf6pDLz46SQfqSc2vncwOjm-jOxvsEJiB4I0RCe8tfWxKFt7eQZ5dfwLpI6LbzJ6Ndmo2KV5YG_SJ7vt2npGJIXGlTLfIznJ0Fj1biwW556f0tgVPYMTThQHLjyXuwsczXueAKMaD7nKMcaW37MFkKNL80Hli1G86MjpdSZPMf8kzNVxUMJKm9yL4yjDAi_ptAyg-GzVT-02w';
  static const String phuQuocSavedUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuAvbZXrevvbdoTDXhDp_SdzILJYjuapnBTCBJS3MvK9B0RiuwoDdkzsNQEvvT0wuDi9MZe8b6sXkCO7pgpv6EFuVoTLwIISSGvTQr0VpTakZa3t2yEYQObteFecANE2Elznc407W0gaoilKaDcwgQOzFEPuYZPG8q7GD7kUvBEz123J5AJVR9jTvKe2d7UwmnoyL4bvHg8Eqf6pkik3hOydc-kgTzGd8RNg31t7hhNd11we8DRcl89dXw';
  static const String hueHistoryUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuD2H21-C54Rhg6Xh404vqiFQHc5x1uwy9ztdFCpBf4naaB_zQepy2Mkvd47lxwIKRxLpRU5-1563Jft19XQGjI-FVW6QsDD56bfr3ZKL1BaLNgpUCguteeVYRPhtHEpiswKv7n9_T2Q27dcyQNbZNObVUhwWc2mgVGB3CAsYQDsE9sw2FIyRf4ZYc0hwl_YKRj6maZOh-lTB2uk-EtiFYyrgHAeBX2sJHswQnc-ZIxDAj7Ie7vYoR39rg';
  static const String daLatHistoryUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuB366eLoCKFXn6tskJ11NnhiwXfgLeFe5JvLVvXtcxNOb2wlcISU4mStaNVtC9x_4RtERZZPmLYDZc1JA0faNfiCSd4xh4JgsF84Sk4xr2yIi_IGfM6uLyHJb6XsffJJQaEMrEpdkFxz8G_1YJdF5ZKIj51tiZzlsylnm3atG6QhRYV8TeFjJHwLncwwlVAuIr_YeyCcYIU8ruyKqyLfKn7pHqNnaPHAahRAoAo4z_HkbpDvj3QTozQMQ';
  static const String baiTuLongCoverUrl =
      'https://lh3.googleusercontent.com/aida-public/AB6AXuCftLhRDxyg9HG-A3i0ahEWr5ZtnCYCPB2X_z_njIyKDHjFqfZukC-d-07v9AuiAuopW8db3pCuUvdJA4d3AAVhbjGfACCxCfd9CIpK1CO22EYJXwlHtraUR_Kq_5_1F4kdkBQmQY0yN3sHS4awMj_mnwFYQsf2L-1uEdWaG-4wexNfJ0ZaaV2wtfS2rrjQ9SIRaRVAqJSZZml8yUobuGKA46rS_pB9YoJ1MoSIJeQ8';
}
