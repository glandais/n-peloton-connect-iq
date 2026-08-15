using Toybox.Application as App;
using Toybox.WatchUi as Ui;
using Toybox.Communications as Comm;
using Toybox.PersistedContent as PC;
using Toybox.Timer as Timer;
using Toybox.System as System;
using Toybox.Lang as Lang;
using Toybox.Graphics as Gfx;

class gimporterApp extends App.AppBase {
    var tracks;
    var trackToStart;
    var canLoadList;
    var status;
    var mIntent;
    var exitTimer;

    function initialize() {
        AppBase.initialize();
        tracks = null;
        canLoadList = true;
        status = "";
        exitTimer = new Timer.Timer();
        mIntent = null;
    }

    // onStart() is called on application start up
    function onStart(state) {
        //loadTrackList();
        status = Rez.Strings.PressStart;
    }

    // onStop() is called when your application is exiting
    function onStop(state) {
        exitTimer.stop();
    }

    // Return the initial view of your application here
    function getInitialView() {
        return [ new gimporterView(), new gimporterDelegate() ];
    }

    function getStatus() {
        return status;
    }

    function getTracks() {
        return tracks;
    }

    function loadTrackList() {
        if (!canLoadList) {
            return;
        }

        tracks = null;
        trackToStart = null;
        mIntent = null;

        var settings = System.getDeviceSettings();

        if (!hasNetworkConnection(settings)) {
            status = Rez.Strings.WaitingForNetwork;
            Ui.requestUpdate();
            return;
        }

        status = Rez.Strings.GettingTracklist;
        canLoadList = false;
        try {
            Comm.makeWebRequest("https://n-peloton.fr/gpx/list.php", {  },
                                {
                                    :method => Comm.HTTP_REQUEST_METHOD_GET,
                                        :responseType => Comm.HTTP_RESPONSE_CONTENT_TYPE_JSON
                                             }, method(:onReceiveTracks)
                );
        } catch( ex ) {
            canLoadList = true;
            status = Rez.Strings.ConnectionFailed;
            System.println("Track list request failed: " + ex.toString());
            Ui.requestUpdate();
        }

        Ui.requestUpdate();

    }

    function hasNetworkConnection(settings) {
        if (settings.phoneConnected) {
            return true;
        }

        return (settings has :connectionInfo) &&
               (settings.connectionInfo has :wifi) &&
               (settings.connectionInfo[:wifi].state == System.CONNECTION_STATE_CONNECTED);
    }

    function onReceiveTracks(responseCode as Lang.Number, data as Lang.Dictionary or Lang.String or PC.Iterator or Null) as Void {
        status = "";
        canLoadList = true;

        if (responseCode != 200) {
            System.println("data == null\nCode " + responseCode.toString() + "\n");
            status = Rez.Strings.ConnectionFailed;
            Ui.requestUpdate();
            return;
        }

        if (!(data instanceof Toybox.Lang.Dictionary)) {
            System.println("data is not Dict");
            status = Rez.Strings.ConnectionFailed;
            Ui.requestUpdate();
            return;
        }

        if (! data.hasKey("tracks")) {
            System.println("data has no track key");
            status = Rez.Strings.ConnectionFailed;
            Ui.requestUpdate();
            return;
        }

        var receivedTracks = data["tracks"];

        if (receivedTracks == null) {
            System.println("tracks == null");
            status = Rez.Strings.NoTracks;
            Ui.requestUpdate();
            return;
        }

        if (!(receivedTracks instanceof Toybox.Lang.Array)) {
            System.println("tracks != Array");
            status = Rez.Strings.NoTracks;
            Ui.requestUpdate();
            return;
        }

        tracks = filterTracks(receivedTracks);
        if (tracks.size() == 0) {
            status = Rez.Strings.NoTracks;
            Ui.requestUpdate();
            return;
        }

        Ui.pushView(new TrackChooser(0), new TrackChooserDelegate(0), Ui.SLIDE_IMMEDIATE);

    }

    function loadTrackNum(index) {
        if ((tracks == null) || (index < 0) || (index >= tracks.size())) {
            status = Rez.Strings.NoTracks;
            canLoadList = true;
            Ui.requestUpdate();
            return;
        }

        System.println("loadTrack: " + tracks[index].toString());

        var trackurl = tracks[index]["url"];
        trackToStart = tracks[index]["title"];

        status = Rez.Strings.Downloading;
        canLoadList = false;

        Ui.pushView(new gimporterView(), new gimporterDelegate(), Ui.SLIDE_IMMEDIATE);
        Ui.requestUpdate();

        try {
            System.println("Downloading FIT");
            Comm.makeWebRequest(trackurl, {  }, {:method => Comm.HTTP_REQUEST_METHOD_GET,:responseType => Comm.HTTP_RESPONSE_CONTENT_TYPE_FIT}, method(:onReceiveTrack) );
        } catch( ex ) {
            canLoadList = true;
            status = Rez.Strings.DownloadNotSupported;
            System.println("Track download request failed: " + ex.toString());
            Ui.requestUpdate();
        }
    }

    function filterTracks(receivedTracks) {
        var validTracks = [];
        for (var i = 0; i < receivedTracks.size(); i++) {
            var track = receivedTracks[i];
            if (!(track instanceof Lang.Dictionary) || !track.hasKey("title") || !track.hasKey("url")) {
                System.println("Ignoring malformed track entry");
                continue;
            }

            var title = track["title"];
            var url = track["url"];
            if (!(title instanceof Lang.String) || !(url instanceof Lang.String) || !isAllowedTrackUrl(url)) {
                System.println("Ignoring invalid track entry");
                continue;
            }
            validTracks.add(track);
        }
        return validTracks;
    }

    function isAllowedTrackUrl(url) {
        if ((url.length() >= 25) && url.substring(0, 25).equals("https://www.n-peloton.fr/")) {
            return true;
        }
        return (url.length() >= 21) && url.substring(0, 21).equals("https://n-peloton.fr/");
    }

    function doExitInto() {
        if (mIntent != null) {
            System.exitTo(mIntent);
            mIntent = null;
        }
    }

    function exitInto(intent) {
        if (intent != null) {
            mIntent = intent;
            exitTimer.start(method(:doExitInto), 200, false);
        }
    }

    function onReceiveTrack(responseCode as Lang.Number, downloads as Lang.Dictionary or Lang.String or PC.Iterator or Null) as Void {
        System.println("onReceiveTrack");

        if (responseCode != 200) {
            System.println("Code: " + responseCode);
            status = Rez.Strings.DownloadFailed;
            canLoadList = true;
            Ui.requestUpdate();
            return;
        }
        else if (downloads == null) {
            System.println("downloads == null");
            status = Rez.Strings.DownloadFailed;
            canLoadList = true;
            Ui.requestUpdate();
            return;
        }
        else if (!(downloads instanceof PC.Iterator)) {
            System.println("downloads is not an iterator");
            status = Rez.Strings.DownloadFailed;
            canLoadList = true;
            Ui.requestUpdate();
            return;
        }
        else {
            var download = downloads.next();
            System.println("onReceiveTrack: " + (download == null ? null : download.getName() + "/" + download.getId()));

            // FIXME: Garmin
            // Without switchToView() the widget is gone
            Ui.switchToView(new gimporterView(), new gimporterDelegate(), Ui.SLIDE_IMMEDIATE);

            status = Rez.Strings.DownloadComplete;

            if (download != null) {
                Ui.requestUpdate();
                exitInto(download.toIntent());
                return;
            }

            status = Rez.Strings.AlreadyDownloaded;

/*
            if (trackToStart.length() > 4) {
                var postfix = trackToStart.substring(trackToStart.length()-4, trackToStart.length()).toLower();
                if (postfix.equals(".fit") || postfix.equals(".gpx")) {
                    trackToStart = trackToStart.substring(0, trackToStart.length()-4);
                }
            }
            if (trackToStart.length() > 15) {
                trackToStart = trackToStart.substring(0, 15);
            }
*/
            var ret = false;

            if (PC has :getAppCourses) {
                System.println("Searching in App courses");
                ret = searchCourse(PC.getAppCourses());
            }
            if (PC has :getCourses) {
                System.println("Searching in courses");
                ret = searchCourse(PC.getCourses());
            }

            if ((ret == false) && (PC has :getAppTracks)) {
                System.println("Searching in App tracks");
                ret = searchCourse(PC.getAppTracks());
            }
            if ((ret == false) && (PC has :getTracks)) {
                System.println("Searching in tracks");
                ret = searchCourse(PC.getTracks());
            }

            if ((ret == false ) && (PC has :getAppRoutes)) {
                System.println("Searching in App routes");
                ret = searchCourse(PC.getAppRoutes());
            }
            if ((ret == false ) && (PC has :getRoutes)) {
                System.println("Searching in routes");
                ret = searchCourse(PC.getRoutes());
            }

            Ui.requestUpdate();
            return;
        }
    }

    function searchCourse(cit) {
        var course;
        var startcourse = null;
        var targetName = normalizeCourseName(trackToStart);

        // Search for the longest coursename matching ours
        while (cit != null) {
            course = cit.next();
            if (course == null) {
                break;
            }
            var courseName = normalizeCourseName(course.getName());
            System.println("Checking if " + targetName + " == " + courseName);
            if (targetName.equals(courseName)) {
                startcourse = course;
                break;
            }
        }

        if (startcourse != null) {
            System.println("Found course: " + startcourse.getName() + " asking for start");
            Ui.popView(Ui.SLIDE_IMMEDIATE);
            canLoadList = true;
            status = Rez.Strings.PressStart;
            // FIXME: Garmin
            // I can't do System.exitTo(course.toIntent())
            // It causes the Fenix5 to be in a strange state
            exitInto(startcourse.toIntent()); // workaround
            return true;
        } else {
            System.println("No course found");
        }
        return false;
    }

    function normalizeCourseName(name) {
        if (name == null) {
            return "";
        }
        var normalized = name.toLower();
        var length = normalized.length();
        if ((length > 11) && normalized.substring(length - 11, length).equals("_course.fit")) {
            normalized = normalized.substring(0, length - 11);
        } else if ((length > 4) && (normalized.substring(length - 4, length).equals(".fit") || normalized.substring(length - 4, length).equals(".gpx"))) {
            normalized = normalized.substring(0, length - 4);
        }
        return normalized;
    }
}



class gimporterView extends Ui.View {
    var app;

    function initialize() {
        View.initialize();
        app = App.getApp();
    }

    function onUpdate(dc) {
        var status = app.getStatus();
        if (status.equals("")) {
            status = Rez.Strings.PressStart;
        }

        var width = dc.getWidth();
        var height = dc.getHeight();
        dc.setColor(Gfx.COLOR_WHITE, Gfx.COLOR_BLACK);
        dc.clear();
        dc.drawText(width / 2, 20, Gfx.FONT_XTINY, Rez.Strings.AppName, Gfx.TEXT_JUSTIFY_CENTER);
        drawStatus(dc, width, height, status);
        dc.drawText(width / 2, height - 25, Gfx.FONT_XTINY, Rez.Strings.AppVersion, Gfx.TEXT_JUSTIFY_CENTER);
    }

    function drawStatus(dc, width, height, status) {
        var font = Gfx.FONT_MEDIUM;
        var maxWidth = width - 20;
        if (dc.getTextWidthInPixels(status, font) > maxWidth) {
            font = Gfx.FONT_SMALL;
        }
        while ((status.length() > 3) && (dc.getTextWidthInPixels(status, font) > maxWidth)) {
            status = status.substring(0, status.length() - 4) + "...";
        }
        dc.drawText(width / 2, height / 2, font, status, Gfx.TEXT_JUSTIFY_CENTER);
    }
}

class gimporterDelegate extends Ui.BehaviorDelegate {
    var app;

    function initialize() {
        BehaviorDelegate.initialize();
        app = App.getApp();
    }

    function onBack() {
        return false;
    }

    function onMenu() {
        if (app.canLoadList) {
            app.loadTrackList();
        }
        return true;
    }

    function onSelect() {
        if (app.canLoadList) {
            app.loadTrackList();
        }
        return true;
    }
}
