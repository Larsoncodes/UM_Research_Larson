
%% Step 1: Load STL and extract mesh data
stl_file = 'Z:\Processing\Neck\Neck_2023\HM6581\HM6581_Muscles_STLs\sternocleidomastoid_left.nii.gz_Segment_1.stl';

fv = stlread(stl_file);
faces = fv.ConnectivityList;
vertices = fv.Points;
fprintf('Loading STL ...\n');
CSA = get_CSA(faces, vertices);


% % VOL = get_VOL(faces,vertices);
% % fprintf('Volume is: %.2f mm^3\n', VOL); % %.2f = float with 2 decimal places
% Output STL
% % [CSA, CSA_stats] = get_CSA(faces, vertices);
% if ~isempty(CSA_stats) && isfield(CSA_stats, 'slice_points')
% export_max_CSA_slice_as_disk(CSA_stats, 1.1); % Let it choose test path
% end
%% "Z:\Processing\Neck\Neck_2023\HF2487\HF2487_Muscles_STLs\prevertebral_left.nii.gz_36_Segment_1.stl"
%% 'Z:\Processing\Neck\Neck_2023\HF4474\HF4474_Muscles_STLs\sternocleidomastoid_right.nii.gz_150_Segment_1.stl'
%% "Z:\Processing\Neck\Neck_2023\HF4474\HF4474_Muscles_STLs\anterior_scalene_right.nii.gz_150_Segment_1.stl';
