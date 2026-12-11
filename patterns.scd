// Patterns library.
//
// - Paterns are stored in the global dictionary ~evnts.
// - An event that is supposed be controlled by MIDI and/or GUI
//   should be defined as Pdef or Pbindef.
(
// Routing
// -----------------------------------------------------------------------------
// Monitoring output
~outDrums = 2;

// Additional buses for separate recording of drum elements.
~outRecHihat = 8; // hihat is stereo
~outRecKick = 10;
~outRecSnare = 11;
~outRecTom = 12;


// Timing
// -----------------------------------------------------------------------------
~bpm = 90;
~beatsPerBar = 4; // 4/4 time signature
~baseQuant = 4;
~clicksPerBeat = 2;
~accentOn = 1; // Accent on the first click of each beat
~accents = ~fillAccents.(~beatsPerBar, ~clicksPerBeat, ~accentOn);
~measure = (1 / ~baseQuant * ~clicksPerBeat) ! 8;
~scheduler = TempoClock.new(~bpm/60)
    .schedAbs(0, { ~scheduler.beatsPerBar_(~beatsPerBar) });


// Buffers
// -----------------------------------------------------------------------------
//
// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>
// WARNING: this is temporary! after making selection of the drum set,
//          delete this and use main:~makeBuffers
~sampleDir = PathName.new("~/Data/Audio/in_pieces/Gmach/samples/");
~bufRead = { |x|
    var baseDir = PathName.new(
        "~/Data/Audio/Drum samples/513TubeDrumHits_Wav_SP/Samples/"
    );
    Buffer.readChannel(s, (baseDir +/+ x).fullPath, channels:[0])
};
~hat = { |n| ~bufRead.("Hats\ &\ Shakers" +/+ n)};
~kck = { |n| ~bufRead.("Kicks" +/+ n)};
~snr = { |n| ~bufRead.("Snares" +/+ n)};
~clp = { |n| ~bufRead.("Claps" +/+ n)};
~cym = { |n| ~bufRead.("Rides & Cymbals" +/+ n)};
~tom = { |n| ~bufRead.("Toms" +/+ n)};
~per = { |n| ~bufRead.("Percussion" +/+ n)};

// Some defaults:
// Hi Hat.
~hihat = ~hat.("1_C6_Hat_SP.wav");

// Open hat.
~ohat = ~hat.("1_C3_Hat_SP.wav");

// Snare.
~snare = ~snr.("2_F#4_Snare_SP.wav");

// Kick.
~kick = ~kck.("1_F5_Kick_SP.wav");

~sli_hi_hat1 = ~hat.("2_E2_Hat_SP.wav");
~sli_hi_hat2 = ~hat.("1_F3_Hat_SP.wav");
~sli_hi_hat3 = ~hat.("1_G3_Hat_SP.wav");

~snare_brush_hard = ~snr.("1_G#2_Snare_SP.wav");
~snare_brush_echo = Buffer.readChannel(
    s,
    (~sampleDir +/+ "snare_brush_echo.wav").fullPath,
    channels:[0]
);
// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>


// Event definitions
// -----------------------------------------------------------------------------
// Warning: every event to be controlled by MIDI should be defined as Pdef!
~evnts = Dictionary.new;

// templates
~tmplHihat_4x4 = { |params|
    var baseEvent = (
        instrument: \bufplay,
        group: Pfunc({~mainGrp}),
        dur: Pseq(~baseQuant.reciprocal ! ~beatsPerBar, inf),
        amp: Pseq([1, \, Pwhite(0.85, 1.0, 1), \], inf), // first beat is an accent
        out: Pfunc({~outDrums}),
        outRec: Pfunc({~outRecHihat})
    );

    // Merge with parameters if provided
    if (params.notNil) {
        baseEvent = baseEvent.putAll(params);
    };

    // Convert Event to array of key-value pairs for Pbind
    baseEvent.asPairs.postln;
};


// Single bar straight patterns.
~hihatOpen_bar_4x4 = Pbind(
    // Place hihat hard Left
    *~tmplHihat_4x4.((buf: Pfunc({ ~ohat }), pan: Pwhite(-0.7, -0.9, inf)))
);

~hihat_bar_8x8 = Pbind(
    // Place hihat hard Left
    *~tmplHihat_4x4.((
        buf: Pfunc({ ~hihat }),
        pan: Pwhite(-0.7, -0.9, inf),
        dur: Pseq(~baseQuant.reciprocal ! (~beatsPerBar * 2), inf),
        amp: Pseq([1, Pwhite(0.85, 0.9)], inf),
    ))
);


)