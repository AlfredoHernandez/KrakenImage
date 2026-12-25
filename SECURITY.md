# Security

Only the latest version gets security fixes.

## Report a problem

Do not write the details in a public issue. On GitHub, open the **Security** tab of this repository and choose **Report a vulnerability**. If you do not see that button, open an issue that only asks for a private way to talk.

Say which version you use, on which platform, and how to repeat the problem. An image file or a small project that shows it helps a lot.

## What the package does with your data

- It downloads images only from the URLs that your app gives it, and from where their servers redirect.
- It keeps the downloaded images on the device, in the caches folder, with their full URLs and the headers of the responses. That includes the signature of a signed URL. The package adds no encryption of its own, and on a Mac without a sandbox other programs of the user can read the files. The [Cache section of the README](README.md#cache) says how to clear or turn off the cache.
- The default loader shares its cookies with `URLSession.shared`: it sends the ones that belong to each server and stores new ones. To clear the cache does not remove them. For no cookies, give `URLSessionImageDataLoader` a session of your own.
- It collects no data about your users. Its [privacy manifest](Sources/KrakenImage/Resources/PrivacyInfo.xcprivacy) says the same to the App Store.
- Apple's ImageIO decodes the images, so its security fixes come with the system.
