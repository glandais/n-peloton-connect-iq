# Ride Course Importer

Garmin Connect IQ app to download and open N-Peloton FIT courses.

* ConnectIQ App: https://apps.garmin.com/en-US/apps/de11adc4-fdbb-40b5-86ac-7f93b47ea5bb
* Android App: https://play.google.com/store/apps/details?id=org.surfsite.gexporter


## HOWTO
* start the Android app https://github.com/gimportexportdevs/gexporter on your mobile device (where your Garmin Connect app runs)
* build and start this Connect IQ app
* select a course to download
* start the course, or download more
* check that the FIT file was imported (e.g. check the courses folder or start an activitiy with the course)

## Edge 540

The Edge 540 / 540 Solar is supported. Build it with a Connect IQ SDK 4.x or newer:

```sh
make DEVICE=edge540 build
```

This build uses an Edge 540-specific Jungle configuration, so only the Edge
540 device profile needs to be installed in the Connect IQ SDK.

## Current watches and Edge devices

`manifest-modern.xml` targets the current Connect IQ 5.x and 6.x watches and
the current Edge family (540, 840, 1040, 1050, Explore 2, MTB, 550, and 850).
The main view is responsive, so it adapts to round and rectangular screens.

Build the distributable multi-device package with:

```sh
make package-modern
```

## TODO
* use the companion SDK
* let the user configure the initial URL/server/port

## iOS
* There is an experimental iOS app https://github.com/clawoo/gexporter-ios
