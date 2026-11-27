اصلاح خطای جهت بردار کلاس ها در MATLAB R2021a

خطای قبلی: RUN_IMPCS_36F_ADDITIONAL_STATISTICS خط 22، خروجی 1x247 به جای 1x1.
علت: کلاس ها بردار سطری و برچسب های فرد بردار ستونی بودند و implicit expansion باعث ماتریس مقایسه شد.
راه حل: عمودی کردن classes/truth، مقایسه هم بعد، و assert طول پیش بینی ها.
همچنین همان خطر پنهان در تابع core_metric فایل RUN_IMPCS_36F_SENSITIVITY اصلاح شد؛ ماتریس onehot عمداً N-by-K است.
کد اصلی اجرای 36 Fold، داده ها و Checkpointها تغییر نکرده اند.

روش: ZIP اصلاحی را روی همان پوشه G:\IMPCS_Calibration_Test استخراج و فایل های هم نام در پوشه IMPCS_36F_Sensitivity_Reviewer را جایگزین کنید.
سپس در MATLAB:
clear RUN_IMPCS_36F_ADDITIONAL_STATISTICS RUN_IMPCS_36F_SENSITIVITY RUN_IMPCS_36F_REVIEWER_ALL
rehash
RUN_IMPCS_36F_REVIEWER_ALL

این بسته فقط از نظر ایستای کد بررسی شده، اجرای MATLAB هنوز توسط کاربر تأیید نشده است.
