# Ride BD Promo Code Guide

## Admin

1. Admin account দিয়ে Ride BD Admin খুলুন।
2. **Promo Code ও Discount Control** অংশে কোড লিখুন (৩–৩২ অক্ষর; A-Z, 0-9, underscore বা hyphen)।
3. Discount Type বাছুন:
   - Percentage: ১–১০০%
   - Fixed Amount: টাকা
4. Minimum Fare দিন। চাইলে Maximum Discount এবং Total Use Limit দিন।
5. Promo Active চালু রেখে **Promo Code সংরক্ষণ** চাপুন।
6. একই কোড আবার দিলে তার discount/limit সেটিংস আপডেট হবে। বন্ধ করতে একই কোড লিখে Promo Active বন্ধ করে সংরক্ষণ করুন।

## Customer

Booking screen-এ Promo Code (ঐচ্ছিক) লিখে Bike/Car ride বুক করুন। Server code, active/inactive status, minimum fare, total-use limit এবং প্রতি Customer-এর limit যাচাই করে discount প্রয়োগ করবে। ভুল/মেয়াদোত্তীর্ণ কোড হলে booking তৈরি হবে না। সফল বুকিংয়ের ক্ষেত্রে মূল ভাড়া, ছাড় এবং Cash payable amount দেখানো হবে।

## হিসাব ও বাতিল

- Cash payment হবে discount বাদ দেওয়ার পরের ভাড়ায়।
- Driver earning ও Admin commission completed ride-এর final fare থেকে হিসাব হবে।
- বাতিল ride-এর promo redemption usage count থেকে বাদ যাবে।
- বর্তমানে প্রতি Customer প্রতি Promo Code একবার ব্যবহার করতে পারবেন; database setting default 1।
