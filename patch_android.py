import os
import re
import sys

def patch_android(app_name):
    # 1. تحديث android/build.gradle (مستوى المشروع) لإصدار AGP متوافق
    root_gradle = f"{app_name}/android/build.gradle"
    if os.path.exists(root_gradle):
        with open(root_gradle, "r", encoding="utf-8") as f:
            content = f.read()
        # فرض إصدار Android Gradle Plugin 8.2.2 (متوافق مع Java 17)
        content = re.sub(
            r'classpath\s+[\'"]com\.android\.tools\.build:gradle:[\d\.]+[\'"]',
            'classpath "com.android.tools.build:gradle:8.2.2"',
            content
        )
        with open(root_gradle, "w", encoding="utf-8") as f:
            f.write(content)
        print(f"✅ Patched {root_gradle}")

    # 2. تحديث android/app/build.gradle (مستوى التطبيق)
    app_gradle = f"{app_name}/android/app/build.gradle"
    if os.path.exists(app_gradle):
        with open(app_gradle, "r", encoding="utf-8") as f:
            content = f.read()

        # أ. تعطيل minify و shrinkResources لتجنب فشل R8/ProGuard السريع
        content = re.sub(r'minifyEnabled\s+true', 'minifyEnabled false', content)
        content = re.sub(r'shrinkResources\s+true', 'shrinkResources false', content)

        # ب. فرض إصدارات SDK متوافقة مع أحدث الإضافات (مثل firebase_auth, url_launcher)
        content = re.sub(r'compileSdkVersion\s+\d+', 'compileSdkVersion 35', content)
        content = re.sub(r'targetSdkVersion\s+\d+', 'targetSdkVersion 35', content)
        content = re.sub(r'minSdkVersion\s+\d+', 'minSdkVersion 23', content)

        # ج. إضافة signingConfig للتوقيع (إذا لم يكن موجودًا)
        if 'signingConfigs' not in content:
            signing_block = """
    signingConfigs {
        release {
            // سيتم استخدام التوقيع الافتراضي للتصحيح إذا لم يتم توفير keystore
            // هذا يمنع فشل البناء في بيئة CI
        }
    }
"""
            # إدراج الكتلة بعد تعريف android {
            content = re.sub(r'(android\s*\{)', r'\1' + signing_block, content, count=1)

        with open(app_gradle, "w", encoding="utf-8") as f:
            f.write(content)
        print(f"✅ Patched {app_gradle}")

    # 3. تحديث gradle-wrapper.properties لاستخدام Gradle 8.7 (متوافق مع AGP 8.2.2)
    wrapper_props = f"{app_name}/android/gradle/wrapper/gradle-wrapper.properties"
    if os.path.exists(wrapper_props):
        with open(wrapper_props, "r", encoding="utf-8") as f:
            content = f.read()
        content = re.sub(
            r'distributionUrl=.*',
            'distributionUrl=https\\://services.gradle.org/distributions/gradle-8.7-bin.zip',
            content
        )
        with open(wrapper_props, "w", encoding="utf-8") as f:
            f.write(content)
        print(f"✅ Patched {wrapper_props}")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: python patch_android.py <app_name>")
        sys.exit(1)
    patch_android(sys.argv[1])
