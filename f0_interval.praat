#*********************************************************************************
#  PROSODIC ANALYSIS: f0 features from sound files and TextGrids
#
#  This script extracts f0 and prosodic features from a folder with sound files
#  and their respective TextGrids.
#  The TextGrid must have an Interval Tier with the speech segments. Intervals
#  with empty labels are ignored.
#
#  REQUIREMENTS
#  - Praat 7.0.01 or higher.
#  - Each sound file needs a TextGrid with the same name (e.g., speech01.wav and
#    speech01.TextGrid). Files without a TextGrid are skipped and listed in the
#    Info window at the end.
#  - Sound files and TextGrids must be in the same folder as this script.
#
#  ANALYSIS
#  For each labeled interval, f0 is estimated with the filtered autocorrelation
#  method, octave jumps are removed and, optionally, the contour is smoothed.
    #  The same measures are computed on three stretches:
    #    whole_ : the whole interval
    #    ini_   : the first Boundary_Window seconds of the interval
    #    fin_   : the last Boundary_Window seconds of the interval
#  Boundary windows are only analysed if the interval is longer than twice the
#  Boundary_Window. Stretches shorter than the minimum duration required for the
#  f0 floor are not analysed.
#
#  MEASURES (per stretch)
#  mean, sd, cv, median, q1, q3, iqr, qcd, min, max, range and baseline of f0
#  (mean - 1.43 * sd); mean velocity and mean absolute velocity (st/s); and the
#  proportion of voiced frames (%).
#  - Measures are given in the unit chosen in Measure_Unit (Hertz or semitones
#    re 100 Hz), except cv and qcd, which are always computed from Hz values,
#    and velocities, which are always in semitones per second.
#  - Values that could not be computed are written as NA.
#
#  OUTPUT
#  A .csv file (name set in Output_File) saved in the same folder as the script,
#  with one row per labeled interval.
#
#  Author: Marcus Martins -- marcusmartins at usp.br
#  Version: v02, dec26
#  This script was debuged using Claude Sonet 5.5 in November 26
#********************************************************************************* 

#*********************************************************************************
# Check Praat version  - must be 7.0.01 or higher
if praatVersion < 7000
	exitScript: "To continue you must update Praat to any 7 version. Yours is ", praatVersion$
endif

#Open the form to set the parameters for prosodic analysis
form Set the parameters for prosodic analysis
    #comment Indicate the folder path with sound and textgrid files
        #word Folder_Path /sounds/folderName
    comment Indicate your audio file's extension
        word  File_Extension .wav
    comment Do you want to use the smoothed f0?
        boolean Smooth_f0 1
        integer Smooth_Bandwidth 3
    comment Indicate the thresholds for f0 analysis (we're using the filtered autocorrelation method)
        real f0_Minimum 50
        real f0_Maximum 800
    comment Indicate the window duration for f0 and voicing analysis at boundaries
        real Boundary_Window 0.300
     comment Unit for pitch parameters
        optionmenu Measure_Unit 1
            option Hertz
            option semitones re 100 Hz
    comment Indicate the reference for st transformation:
        sentence Reference_St "semitones re 100 Hz"
    comment Indicate the Interval Tier for analysis (must contain at least one character)
        integer Interval_Tier 1
    comment Name the output file (it will be saved in the same folder as the script)
        word Output_File output_f0.csv
endform

# Shortest stretch of sound on which pitch analysis is attempted
min_dur = 3 / f0_Minimum

#*********************************************************************************
# PROCEDURES (defined before the main loop)
#*********************************************************************************

# Creates a pitch object (octave jumps removed, optionally smoothed) for t1-t2
procedure extractPitch (.sound, .t1, .t2)
    selectObject: .sound
    .part = Extract part: .t1, .t2, "rectangular", 1.0, "yes"
    .pitch = To Pitch (filtered autocorrelation): 0, f0_Minimum, f0_Maximum, 15, "no", 0.03, 0.09, 0.5, 0.055, 0.35, 0.14
    removeObject: .part

    selectObject: .pitch
    .killed = Kill octave jumps
    removeObject: .pitch
    .pitch = .killed

    if smooth_f0 = 1
        selectObject: .pitch
        .smoothed = Smooth: smooth_Bandwidth
        removeObject: .pitch
        .pitch = .smoothed
    endif

    selectObject: .pitch
    .nframes = Get number of frames
    .delta_time = Get time step
    .voiced = Count voiced frames
    .vprop = (.voiced / .nframes) * 100
endproc


# Descriptive statistics of a pitch object. Result: .line$ (comma-separated)
procedure pitchParameters (.pitch_obj, .duration, .bound_window, .delta_time, .measure$)
    .mean = undefined
    .sd = undefined
    .cv = undefined
    .median = undefined
    .q1 = undefined
    .q3 = undefined
    .iqr = undefined
    .qcd = undefined
    .min = undefined
    .max = undefined
    .range = undefined
    .baseline = undefined

    if .duration > (2 * .bound_window) and .delta_time > 0
        selectObject: .pitch_obj

        .mean = Get mean: 0, 0, .measure$
        if .measure$ = "Hertz"
            .sd = Get standard deviation: 0, 0, "Hertz"
        else
            .sd = Get standard deviation: 0, 0, "semitones"
        endif
        .median = Get quantile: 0, 0, 0.5, .measure$
        .q1 = Get quantile: 0, 0, 0.25, .measure$
        .q3 = Get quantile: 0, 0, 0.75, .measure$
        .min = Get minimum: 0, 0, .measure$, "Parabolic"
        .max = Get maximum: 0, 0, .measure$, "Parabolic"

        # Hz-based values (CV and QCD only make sense on a ratio scale)
        .mean_hz = Get mean: 0, 0, "Hertz"
        .sd_hz = Get standard deviation: 0, 0, "Hertz"
        .q1_hz = Get quantile: 0, 0, 0.25, "Hertz"
        .q3_hz = Get quantile: 0, 0, 0.75, "Hertz"

        if .mean_hz <> undefined and .sd_hz <> undefined
            if .mean_hz <> 0
                .cv = (.sd_hz / .mean_hz) * 100
            endif
        endif

        if .mean <> undefined and .sd <> undefined
            .baseline = .mean - (1.43 * .sd)
        endif

        if .q1 <> undefined and .q3 <> undefined
            .iqr = .q3 - .q1
        endif

        if .q1_hz <> undefined and .q3_hz <> undefined
            if (.q3_hz + .q1_hz) <> 0
                .qcd = (.q3_hz - .q1_hz) / (.q3_hz + .q1_hz)
            endif
        endif

        if .min <> undefined and .max <> undefined
            .range = .max - .min
        endif
    endif

    .line$ = fixed$(.mean, 3) + "," + fixed$(.sd, 3) + "," + fixed$(.cv, 3) + "," + fixed$(.median, 3) + "," + fixed$(.q1, 3) + "," + fixed$(.q3, 3) + "," + fixed$(.iqr, 3) + "," + fixed$(.qcd, 3) + "," + fixed$(.min, 3) + "," + fixed$(.max, 3) + "," + fixed$(.range, 3) + "," + fixed$(.baseline, 3)
endproc


# Mean velocity (signed and absolute) between consecutive frames, in units/s
procedure meanVelPitch (.pitch_obj, .delta_time, .unit$)
    .mean_vel = undefined
    .mean_absvel = undefined
    selectObject: .pitch_obj
    .n = Get number of frames
    if .n >= 2 and .delta_time > 0
        .sum = 0
        .sum_abs = 0
        .count = 0
        for .f from 1 to .n - 1
            .st1 = Get value in frame: .f, .unit$
            .st2 = Get value in frame: .f + 1, .unit$
            if .st1 <> undefined and .st2 <> undefined
                .v = (.st2 - .st1) / .delta_time
                .sum = .sum + .v
                .sum_abs = .sum_abs + abs(.v)
                .count = .count + 1
            endif
        endfor
        if .count > 0
            .mean_vel = .sum / .count
            .mean_absvel = .sum_abs / .count
        endif
    endif
endproc

# Full analysis of one stretch (t1-t2). Result: .line$
procedure analyseWindow (.sound, .t1, .t2, .dur, .bound)
    .win = .t2 - .t1
    if .win >= min_dur and .dur > (2 * .bound)
        @extractPitch: .sound, .t1, .t2
        .pitch = extractPitch.pitch
        .delta_time = extractPitch.delta_time
        .vprop = extractPitch.vprop

        @pitchParameters: .pitch, .dur, .bound, .delta_time, measure_Unit$
        .params$ = pitchParameters.line$

        @meanVelPitch: .pitch, .delta_time, "semitones re 100 Hz"
        .vel$ = fixed$(meanVelPitch.mean_vel, 3) + "," + fixed$(meanVelPitch.mean_absvel, 3)

        removeObject: .pitch
        .line$ = .params$ + "," + .vel$ + "," + fixed$(.vprop, 2)
    else
        .line$ = "NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA,NA"
    endif
endproc

#*********************************************************************************
# List the audio files (same folder as the script)
#*********************************************************************************
file_list = Create Strings as file list: "sound_list", "*" + file_Extension$
num_files = Get number of strings
if num_files = 0
    exitScript: "Warning! Couldn't find any file. Check the file extension and the folder of the script."
endif


#*********************************************************************************
# Output file and header
#*********************************************************************************
group$ = "meanf0,sdf0,cvf0,medianf0,q1f0,q3f0,iqrf0,qcdf0,minf0,maxf0,rangef0,baselinef0,mean_vel_st,mean_absvel_st,voiced_prop"

header$ = "filename,label,dur_s"
header$ = header$ + ",whole_" + replace$(group$, ",", ",whole_", 0)
header$ = header$ + ",ini_" + replace$(group$, ",", ",ini_", 0)
header$ = header$ + ",fin_" + replace$(group$, ",", ",fin_", 0)

deleteFile: output_File$
Text writing preferences: "UTF-8"
writeFileLine: output_File$, header$


#*********************************************************************************
# Main loop
#*********************************************************************************
clearinfo
not_found$ = ""
not_textgrid = 0
n_rows = 0

for file from 1 to num_files
    selectObject: "Strings sound_list"
    sound_file$ = Get string: file
    sound = Read from file: sound_file$
    filename$ = selected$("Sound")

    txgrid_file$ = filename$ + ".TextGrid"
    if fileReadable(txgrid_file$)
        textgrid = Read from file: txgrid_file$
        num_intervals = Get number of intervals: interval_Tier

        for i from 1 to num_intervals
            selectObject: textgrid
            start = Get start time of interval: interval_Tier, i
            end = Get end time of interval: interval_Tier, i
            label$ = Get label of interval: interval_Tier, i

            if label$ <> ""
                dur = end - start
                bound_window = boundary_Window

                # Whole interval (bound = 0 -> only requires dur > 0)
                @analyseWindow: sound, start, end, dur, bound_window
                whole$ = analyseWindow.line$

                # Initial window
                @analyseWindow: sound, start, start + bound_window, dur, bound_window
                ini$ = analyseWindow.line$

                # Final window
                @analyseWindow: sound, end - bound_window, end, dur,bound_window
                fin$ = analyseWindow.line$

                label_csv$ = replace$(label$, """", "'", 0)
                row$ = filename$ + ",""" + label_csv$ + """," + fixed$(dur, 3) + "," + whole$ + "," + ini$ + "," + fin$
                row$ = replace$(row$, "--undefined--", "NA", 0)
                appendFileLine: output_File$, row$
                n_rows = n_rows + 1
            endif
        endfor

       removeObject: textgrid
    else
        not_found$ = not_found$ + filename$ + newline$
        not_textgrid = not_textgrid + 1
    endif

    removeObject: sound
endfor

select all
Remove

#=========================================================================================
#       Print final informations
#=========================================================================================  

appendInfoLine: "--------------------------------------------------------"
if not_textgrid > 0
    appendInfoLine: "ALERT - ", not_textgrid, " audiofiles were not processed because the TextGrid was not found. List:"
    appendInfoLine: "- ", not_found$
    appendInfoLine: (num_files - not_textgrid), " of ", num_files, " audiofiles has been processed"
    appendInfoLine: "Results saved in: ", output_File$

else
    appendInfoLine: "Finished. ", (num_files - not_textgrid), " audiofiles has been processed"
    appendInfoLine: "Results saved in: ", output_File$

endif