
function [x_smooth, y_smooth, z_smooth, spline_struct] = CenterLine_smoothing(x_center, y_center, z_center, num_points)
%CENTERLINE_SMOOTHING Fit a smooth 3D cubic spline to the centerline points
% Inputs:
% - x_center, y_center, z_center: vectors of voxel centerline coordinates
% - num_points: number of points to sample along the smoothed spline
% Outputs:
% - x_smooth, y_smooth, z_smooth: smoothed line coordinates
% - spline_struct: struct containing piecewise polynomial models
 if nargin < 15
 num_points = 150; % default resolution
 end
 % Ensure vectors are column vectors
 x_center = x_center(:);
 y_center = y_center(:);
 z_center = z_center(:);
 % Parameterize points by cumulative distance (arc length approx)
 dists = [0; cumsum(sqrt(diff(x_center).^2 + diff(y_center).^2 + diff(z_center).^2))];
 % Fit cubic splines to X, Y, Z independently over arc length
 spline_struct.x = spline(dists, x_center);
 spline_struct.y = spline(dists, y_center);
 spline_struct.z = spline(dists, z_center);
 % Evaluate smoothed spline at evenly spaced arc lengths
 t_smooth = linspace(0, dists(end), num_points);
 x_smooth = ppval(spline_struct.x, t_smooth);
 y_smooth = ppval(spline_struct.y, t_smooth);
 z_smooth = ppval(spline_struct.z, t_smooth);
 
end
% % % % %CENTERLINE_SMOOTHING Fit a smooth 3D cubic spline to the centerline points.
% % % % % Automatically orients the line along its longest axis before smoothing.
% % % % % Inputs:
% % % % % - x_center, y_center, z_center: vectors of voxel centerline coordinates
% % % % % - num_points: number of points to sample along the smoothed spline
% % % % % Outputs:
% % % % % - x_smooth, y_smooth, z_smooth: smoothed line coordinates (aligned to original space)
% % % % % - spline_struct: struct containing piecewise polynomial models
% % % %
% % % % if nargin < 4
% % % % num_points = 150;
% % % % end
% % % %
% % % % % Ensure column vectors
% % % % x_center = x_center(:);
% % % % y_center = y_center(:);
% % % % z_center = z_center(:);
% % % %
% % % % % Combine points
% % % % P = [x_center, y_center, z_center];
% % % %
% % % % % Determine dominant axis
% % % % ranges = range(P, 1);
% % % % [~, dom_axis] = max(ranges); % 1=X, 2=Y, 3=Z
% % % %
% % % % % If not Z, rotate to make dominant axis align with Z
% % % % R = eye(3);
% % % % if dom_axis == 1
% % % % R = angle2dcm(0, pi/2, 0, 'XYZ'); % X → Z
% % % % elseif dom_axis == 2
% % % % R = angle2dcm(-pi/2, 0, 0, 'XYZ'); % Y → Z
% % % % end
% % % %
% % % % P_rot = (R * P')';
% % % %
% % % % % Arc length parameterization on rotated line
% % % % dists = [0; cumsum(sqrt(sum(diff(P_rot).^2, 2)))];
% % % %
% % % % % Fit splines in rotated space
% % % % spline_struct.x = spline(dists, P_rot(:,1));
% % % % spline_struct.y = spline(dists, P_rot(:,2));
% % % % spline_struct.z = spline(dists, P_rot(:,3));
% % % %
% % % % t_smooth = linspace(0, dists(end), num_points);
% % % % x_rot = ppval(spline_struct.x, t_smooth);
% % % % y_rot = ppval(spline_struct.y, t_smooth);
% % % % z_rot = ppval(spline_struct.z, t_smooth);
% % % %
% % % % % Rotate smoothed back to original orientation
% % % % R_inv = inv(R);
% % % % smoothed_rot = [x_rot(:), y_rot(:), z_rot(:)] * R_inv';
% % % %
% % % % x_smooth = smoothed_rot(:,1);
% % % % y_smooth = smoothed_rot(:,2);
% % % % z_smooth = smoothed_rot(:,3);
% % % % end
