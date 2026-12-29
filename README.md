#  PROSODIC ANALYSIS: f0 features from sound files and TextGrids

This script extracts f0 and prosodic features from a folder with sound files and their respective TextGrids.
The TextGrid must have an Interval Tier with the speech segments. Intervals with empty labels are ignored.

##  Requirements:
- Praat 7.0.01 or higher.
- Each sound file needs a TextGrid with the same name (e.g., speech01.wav and speech01.TextGrid). Files without a TextGrid are skipped and listed in the Info window at the end.)
- Sound files and TextGrids must be in the same folder as this script.
- TextGrid must have at least one Interval Tier with two boundaries and labeled. 
  
##  Analysis:
For each labeled interval, f0 is estimated with the filtered autocorrelation method, octave jumps are removed and, optionally, the contour is smoothed.
The same measures are computed on three stretches:
- whole_ : the whole interval
- ini_   : the first Boundary_Window seconds of the interval
- fin_   : the last Boundary_Window seconds of the interval
- Boundary windows are only analysed if the interval is longer than twice the Boundary_Window (defined by the user). Stretches shorter than the minimum duration required for the  f0 floor are not analysed. The minimum duration is defined by 3/f0_minimun

##  Measures (per stretch):
mean, sd, cv, median, q1, q3, iqr, qcd, min, max, range and baseline of f0 (mean - 1.43 * sd) (Lindh; Eriksson, 2007); mean velocity and mean absolute velocity (st/s); and the  proportion of voiced frames (%).
Measures are given in the unit chosen in Measure_Unit (Hertz or semitones re 100 Hz), except cv and qcd, which are always computed from Hz values, and velocities, which are always in semitones per second.
Values that could not be computed are written as NA.


##  Output
A .csv file (name set in Output_File) saved in the same folder as the script, with one row per labeled interval.

###  Version: v.2.0, Dec 26 - Cumulative windowing F0 extraction
 - changes in how f0 is measured: cv and qcd are computed in Hz
 - implementation of three procedures: extractPitch, pitchParameters and meanVelPitch


### References
Lindh, J., & Eriksson, A. (2007). Robustness of long time measures of fundamental frequency. Interspeech 2007, 2025–2028. ISCA. https://doi.org/10.21437/Interspeech.2007-166

