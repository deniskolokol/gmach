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
~sampleBaseDir = PathName.new("~/Data/Audio/Drum samples/513TubeDrumHits_Wav_SP/Samples/");

~bufRead = { |key, dir, baseDir=nil|
    var sampleDir = if (baseDir.isNil) { ~sampleBaseDir } { baseDir };
    var path = (sampleDir +/+ dir).fullPath;
    var buffer = currentEnvironment[key];

    if (buffer.notNil and: { buffer.path != path }) {
        buffer.free;
        buffer = nil;
    };

    if (buffer.isNil) {
        buffer = Buffer.readChannel(s, path, channels:[0]);
        currentEnvironment.put(key, buffer);
    };

    buffer
};

// Some defaults:
// Hi Hat.
~hihat = ~bufRead.(\hihat, "Hats\ &\ Shakers" +/+ "1_C6_Hat_SP.wav");

// Open hat.
~ohat = ~bufRead.(\ohat, "Hats\ &\ Shakers" +/+ "1_C3_Hat_SP.wav");

// Snare.
~snare = ~bufRead.(\snare, "Snares" +/+ "2_F#4_Snare_SP.wav");

// Kick.
~kick = ~bufRead.(\kick, "Kicks" +/+ "1_F5_Kick_SP.wav");

~sli_hi_hat1 = ~bufRead.(\sli_hi_hat1, "Hats\ &\ Shakers" +/+ "2_E2_Hat_SP.wav");
~sli_hi_hat2 = ~bufRead.(\sli_hi_hat2, "Hats\ &\ Shakers" +/+ "1_F3_Hat_SP.wav");
~sli_hi_hat3 = ~bufRead.(\sli_hi_hat3, "Hats\ &\ Shakers" +/+ "1_G3_Hat_SP.wav");

~snare_brush_hard = ~bufRead.(\snare_brush_hard, "Snares" +/+ "1_G#2_Snare_SP.wav");
~snare_brush_echo = ~bufRead.(
    \snare_brush_echo,
    "snare_brush_echo.wav",
    PathName.new("~/Data/Audio/in_pieces/Gmach/samples/")
);
// >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>


// Event definitions
// -----------------------------------------------------------------------------
// Warning: every event to be controlled by MIDI should be defined as Pdef!
~evnts = Dictionary.new;

// Functions that prepare events for Pbinds
~prep_hat_4x4 = { |params|
    var baseEvent = (
        instrument: \bufplay,
        group: Pfunc({~mainGrp}),
        dur: Pseq(~baseQuant.reciprocal ! ~beatsPerBar),

        // default is the sparse hihat pattern with the accent on the first beat,
        // but it can be overridden by params.
        amp: Pseq([1, \, Pwhite(0.85, 1.0, 1), \]),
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

~prep_kick_4x4 = { |params|
    // Warning: if kick is too loud, set its amplitude in the params (e.g. to
    // 0.8) to leave some headroom for reverb and other effects.
    var baseEvent = (
        instrument: \bufplay,
        buf: Pfunc({ ~kick }),
        group: Pfunc({~mainGrp}),
        dur: Pseq(~baseQuant.reciprocal ! ~beatsPerBar),
        amp: Pseq([1, Rest(), Rest(), Rest()]),
        pan: 0, // kick is at dead center
        out: Pfunc({~outDrums}),
        outRec: Pfunc({~outRecKick})
    );

    // Merge with parameters if provided
    if (params.notNil) {
        baseEvent = baseEvent.putAll(params);
    };

    // Convert Event to array of key-value pairs for Pbind
    baseEvent.asPairs.postln;
};

~prep_snare_4x4 = { |params|
    // Warning: if kick is too loud, set its amplitude in the params (e.g. to
    // 0.8) to leave some headroom for reverb and other effects.
    var baseEvent = (
        instrument: \bufplay,
        buf: Pfunc({ ~snare }),
        group: Pfunc({~mainGrp}),
        dur: Pseq(~baseQuant.reciprocal ! ~beatsPerBar),
        amp: Pseq([Rest(), Rest(), 1, Rest()]),
        pan: -0.3, // snare is slightly left
        out: Pfunc({~outDrums}),
        outRec: Pfunc({~outRecSnare})
    );

    // Merge with parameters if provided
    if (params.notNil) {
        baseEvent = baseEvent.putAll(params);
    };

    // Convert Event to array of key-value pairs for Pbind
    baseEvent.asPairs.postln;
};


// Single bar straight patterns.
~oHat_bar_4x4 = Pbind(
    // Place open hat hard Right
    *~prep_hat_4x4.((buf: Pfunc({ ~ohat }), pan: Pwhite(0.7, 0.9)))
);

// Note \pan: from a drummer's perspective, closed hat is on the left
~hihat_support1_bar_4x4 = Pbind(
    *~prep_hat_4x4.((
        buf: Pfunc({ ~hihat }),
        amp: Pseq([Pwhite(0.85, 1.0, 1), Rest(), Rest(), Rest()]),
        pan: Pwhite(-0.4, -0.6)
    ))
);

~hihat_supportSliding_bar_4x4 = Pbind(
    *~prep_hat_4x4.((
        buf: Pfunc({ [~sli_hi_hat1, ~sli_hi_hat2, ~sli_hi_hat3].choose }),
        amp: Pseq([
            Pseq((Rest() ! 7) ++ [Pxrand([0, Pwhite(0.2, 0.8, 1)], 1)], 1),
            Pseq((Rest() ! 7) ++ [1], 1),
        ]),
        pan: Pwhite(-0.4, -0.6)
    ))
);

~hihat_bar_8x8= Pbind(
    *~prep_hat_4x4.((
        buf: Pfunc({ ~hihat }),
        pan: Pwhite(-0.4, -0.6),
        dur: Pseq(~baseQuant.reciprocal / 2 ! (~beatsPerBar * 2)),
        amp: Pseq(
            [1, Rest(), Pwhite(0.85, 1.0, 1), Rest(), 1, Rest(), Pwhite(0.85, 1.0, 1), Rest()]
        )
    ))
);


~kick_bar_4x4 = Pbind( *~prep_kick_4x4.());

~snare_bar_4x4 = Pbind( *~prep_snare_4x4.());
~snare_fill_1_4x4 = Pbind( *~prep_snare_4x4.((
    amp: Pseq([Rest(), 1, Rest(), 1, Rest(), Rest(), 1, Rest()]),
    dur: Pseq(~baseQuant.reciprocal / 2 ! (~beatsPerBar * 2))
    )));

// Straight beats (one bar)
~beat_main1_bar_4x4 = Pdef(\beat_main1_bar_4x4,
    Ptpar([
        0.0, ~hihat_bar_8x8,
        0.0, ~kick_bar_4x4,
        0.0: ~snare_bar_4x4,
    ])
);

// Drum fills
~fill_main1_bar_1 = Pdef(\beat_main1_bar_fill1,
    Ptpar([
        0.0, ~hihat_bar_8x8,
        0.0, ~kick_bar_4x4,
        0.0: ~snare_fill_1_4x4,
    ])
);


// Complete drum lines
~evnts[\beat_intro_openHat_bar_4x4] = Pdef(\beat_intro_openHat_bar_4x4,
    Ptpar([
        0.0, ~oHat_bar_4x4,
        0.0, ~hihat_support1_bar_4x4,
        0.0, ~hihat_supportSliding_bar_4x4,
    ])
);

~evnts[\beat_intro_bar_4x4] = Pdef(\beat_intro_bar_4x4,
    Ptpar([
        0.0, ~oHat_bar_4x4,
        0.0, ~hihat_support1_bar_4x4,
        6.0, ~hihat_supportSliding_bar_4x4,

        // Starts from the 4th bar, so that the first 3 bars are just hihat.
        16.0, ~kick_bar_4x4,
    ])
);

// WARNING: fix ~fill_main1_bar_1!
// Main beat 1
~evnts[\beat_main1] = Pdef(\beat_main1,
    Pseq([
        ~beat_main1_bar_4x4,
        Pwrand([~beat_main1_bar_4x4, ~fill_main1_bar_1], [0.7, 0.3]),
        ~beat_main1_bar_4x4,
        ~fill_main1_bar_1,
    ], inf)
);

)