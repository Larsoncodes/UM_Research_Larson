Calculate Volume ( get_VOL.m)
function VOL = get_VOL(faces, vertices)
%GET_VOL Calculates volume enclosed by a triangular mesh.
%
% VOL = get_VOL(faces, vertices)
%
% Inputs:
% faces - Nx3 array of triangle vertex indices
% vertices - Mx3 array of XYZ vertex positions
%
% Output:
% VOL - Scalar volume of the mesh in same units as vertex coordinates
%
% This function assumes the mesh is:
% - Closed (watertight)
% - Triangular
% - Consistently oriented (normals facing inward or outward)
%
% Volume is computed using the divergence theorem:
% V = (1/6) * Σ dot(v1, cross(v2, v3))
 % Initialize volume accumulator
 VOL = 0;
 % Loop over each face
 for i = 1:size(faces, 1)
 % Get triangle vertex coordinates
 v1 = vertices(faces(i,1), :);
 v2 = vertices(faces(i,2), :);
 v3 = vertices(faces(i,3), :);
 % Compute signed volume of the tetrahedron formed with origin
 tetra_vol = dot(v1, cross(v2, v3)) / 6;
 % Accumulate total volume
 VOL = VOL + tetra_vol;
 end
 % Final volume is the absolute value (to handle orientation)
 VOL = abs(VOL);
end
