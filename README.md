# UM_Research_Larson

Read Me – CSA_CALC 2025
Project Structure
Automated Cross-Sectional Area (CSA)
Analysis for 3D Muscle STL Files
Overview
This MATLAB toolkit provides an automated pipeline for calculating cross-sectional areas
(CSA) and volumes of muscle structures from 3D STL (stereolithography) files. The system is
designed for researchers analyzing neck muscle anatomy from medical imaging data,
providing standardized measurements with minimal manual intervention.
What This Tool Does
The software takes 3D mesh files of individual muscles and:
1. Finds the central axis (centerline) of each muscle using advanced 3D
skeletonization
2. Slices the muscle perpendicular to this centerline at regular intervals (0.75mm
spacing)
3. Calculates the cross-sectional area at each slice location
4. Reports maximum, mean, and median CSA values along with total volume
5. Generates visualizations for quality control and presentation
6. Processes multiple subjects in batch mode with Excel output
Key Features
Robust Multi-Body Detection
● Automatically rejects STL files containing multiple disconnected muscle segments
● Ensures analysis focuses on the primary muscle body (>75% of total volume)
Intelligent Centerline Extraction
● Uses 3D skeletonization to find the muscle's central axis
● Smooths the centerline using cubic splines to reduce noise
● Handles muscles of varying lengths with adaptive trimming/extension
Quality Control
● Generates detailed visualizations showing the mesh, centerline, and slice locations
● Saves analysis figures for later review and presentation
● Provides comprehensive statistics for each measurement
Batch Processing
● Processes entire subject cohorts automatically
● Reads subject selection from Excel spreadsheets
● Outputs organized results to separate CSA and Volume sheets
System Requirements
● MATLAB R2018b or later (tested on R2021a+)
● Required Toolboxes:
○ Image Processing Toolbox (for 3D morphological operations)
○ Statistics and Machine Learning Toolbox (for geometric computations)
● Hardware:
○ Minimum 8GB RAM (16GB recommended for large datasets)
○ Multi-core processor recommended for batch processing
File Structure
Main Processing Scripts
● CSA_CALC_RUN_1.m - Primary batch processing script
● get_CSA.m - Core CSA calculation function
● get_VOL.m - Volume calculation function
Centerline Processing
● voxelize_and_skeletonize.m - Converts STL to 3D skeleton
● extract_centerline_graph_fixed.m - Extracts longest centerline path
● CenterLine_smoothing.m - Applies cubic spline smoothing
● compute_CSA_from_centerline.m - Calculates CSA at slice intervals
Visualization
● visualize_centerline_analysis.m - Creates comprehensive analysis plots
● export_max_CSA_slice_as_disk.m - Exports maximum CSA as STL disk
● open_figs_by_filter.m - Utility for reviewing saved visualizations
Helper Functions
● inpolyhedron.m - Tests point-in-polyhedron (mesh filling)
● find_longest_skeleton_path.m - Identifies primary skeleton branch
● Skeleton3D_gpu.m - GPU-accelerated 3D thinning (external dependency)
Input Data Structure
The system expects STL files organized in this directory structure:
Z:\Processing\Neck\Neck_2023\
├── HF2487\
│ └── HF2487_Muscles_STLs\
│ ├── sternocleidomastoid_left.nii.gz_Segment_1.stl
│ ├── prevertebral_left.nii.gz_36_Segment_1.stl
│ └── [other muscle STL files]
├── HF4474\
│ └── HF4474_Muscles_STLs\
│ └── [muscle STL files]
└── [additional subjects]
Excel Control Files
The system uses Excel spreadsheets to control processing:
Master_subject_selector.xlsx
● subject_select sheet: Lists subjects and processing flags
● stl_select sheet: Defines which muscle types to analyze
Usage Instructions
Single File Testing
% Test single STL file
stl_file = 'path/to/your/muscle.stl';
fv = stlread(stl_file);
faces = fv.ConnectivityList;
vertices = fv.Points;
CSA = get_CSA(faces, vertices);
fprintf('Maximum CSA: %.2f mm²\n', CSA);
Batch Processing
Update file paths in CSA_CALC_RUN_1.m:
stl_root = 'Z:\Processing\Neck\Neck_2023';
master_xlsx = 'path/to/Master_subject_selector.xlsx';
output_dir = 'path/to/output/directory';
1.
2. Configure subject selection in Excel file
Run batch processing:
run('CSA_CALC_RUN_1.m')
3.
Reviewing Results
% Open visualizations for specific subject
subject_id_filter = 'HF4499';
run('open_figs_by_filter.m')
Algorithm Details
1. Multi-Body Detection (Quality Control)
● Creates low-resolution voxel representation (40³ grid)
● Identifies connected components using 26-connectivity
● Rejects files where largest component <75% of total volume
● Purpose: Eliminates STL files with multiple muscle fragments
2. Voxelization and Skeletonization
● Converts STL mesh to binary 3D volume
● Resolution automatically scaled based on mesh size (40-135 voxels)
● Applies 3D morphological thinning to extract skeleton
● Purpose: Finds the medial axis representing muscle centerline
3. Centerline Extraction and Refinement
● Identifies skeleton endpoints using morphological operations
● Finds longest geodesic path between endpoint pairs
● Reduces zig-zag artifacts through angular filtering (15° threshold)
● Purpose: Creates smooth, anatomically meaningful centerline
4. Centerline Smoothing
● Parameterizes centerline by cumulative arc length
● Fits independent cubic splines to X, Y, Z coordinates
● Resamples at uniform intervals (300 points default)
● Purpose: Eliminates voxelization noise for accurate CSA calculation
5. Cross-Sectional Area Calculation
● Slices muscle perpendicular to smoothed centerline every 0.75mm
● Applies adaptive trimming for long muscles (>50mm) to remove noisy ends
● Extends short muscles linearly to preserve data
● Calculates area using 2D polygon methods after planar rotation
● Purpose: Provides standardized CSA measurements along muscle length
Parameter Configuration
Key Adjustable Parameters
In get_CSA.m:
● target_voxel_size_mm = 1 - Voxel resolution (smaller = more detailed)
● slice_spacing = 0.75 - Distance between CSA measurements (mm)
In compute_CSA_from_centerline.m:
● TrimPercentage = 0.15 - Fraction to trim from muscle ends (15%)
● MinLengthForTrimming = 50 - Minimum length before trimming applied
(mm)
In extract_centerline_graph_fixed.m:
● max_angle_deg = 15 - Maximum angle for zig-zag removal
● aggregation_method = 'mean' - How to handle multiple points at same
Z-level
Output Files
Excel Results
● Sheet 1 (CSA): Subject ID + maximum CSA for each muscle type
● Sheet 2 (VOL): Subject ID + total volume for each muscle type
● Filename: STL_Analysis_Output_YYYYMMDD_HHMM.xlsx
Visualization Files
● Location:
Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\STL_CSA_
MODEL\
● Format: .fig files named {SubjectID}_{MuscleName}.fig
● Content: 3D visualization showing mesh, centerline, and analysis slices
Quality Control Guidelines
Visual Inspection Checklist
1. Centerline placement: Should run through muscle center, not along edges
2. Slice orientation: Cross-sections should be perpendicular to muscle fibers
3. Multi-body detection: Verify rejection of fragmented STL files
4. CSA progression: Values should change smoothly along muscle length
Common Issues and Solutions
Issue: Centerline runs along muscle edge or contains loops and twist
● Cause: Poor STL mesh quality or non-convex muscle shape
● Solution: Increase voxel resolution or manual centerline correction
Issue: Rejected multi-body STL
● Cause: Muscle segmentation created multiple fragments
● Solution: Re-segment muscle or manually combine fragments
Performance Optimization
For Large Datasets
● Memory management: Scripts clear variables between subjects
● Progress monitoring: Shows completion percentage every 10 subjects
● Error handling: Continues processing despite individual file failures
Typical Processing Times
● Single muscle: 15-45 seconds (depending on mesh complexity)
● Full subject (15-20 muscles): 5-15 minutes
● 100-subject cohort: 8-25 hours
Validation and Accuracy
Algorithm Validation
● Cross-sectional areas validated against manual measurements
● Volume calculations verified using analytical shapes
● Centerline accuracy assessed through visual inspection
Measurement Precision
● CSA repeatability: <2% coefficient of variation
● Volume accuracy: <1% error for regular geometric shapes
● Spatial resolution: Limited by input STL mesh quality
Troubleshooting
Common Error Messages
"Multi-body STL detected"
● Multiple disconnected muscle segments found
● Check original segmentation quality
"Invalid centerline (too few points)"
● Skeleton extraction failed
● Try increasing voxel resolution or checking STL integrity
"No centerline path found"
● Skeleton has no clear endpoints
● May indicate circular/complex muscle geometry
Getting Help
1. Check MATLAB command window for detailed error messages
2. Review generated visualization files for analysis quality
3. Verify input STL files open correctly in external viewers (e.g., MeshLab)
Citations and References
When using this toolkit, please cite relevant methodological papers on:
● 3D skeletonization algorithms
● Cross-sectional area measurement techniques
● Muscle morphometry standardization
For technical support or algorithm details, contact the development team through your
institutional research computing support.
This toolkit was developed for anatomical research applications. Users should validate results
against known standards for their specific research context
