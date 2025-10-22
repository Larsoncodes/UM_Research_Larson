function xsec_pts = XsecByPlane(vertices,faces,xsec_plane)
% xsec_plane is defined as [vert_on_plane; vec1_on_plane; vec2_on_plane]
% matrix holds all triangle mesh edges
tri_edges = [faces(:,1:2); faces(:,2:3); faces(:,3), faces(:,1)];
% find the nodes belongs to each ends of the edges
n1 = vertices(tri_edges(:,1),:);
n2 = vertices(tri_edges(:,2),:);
% check if plane pass through the edge by calculate node to plane distance
plane_norm = cross(xsec_plane(2,:), xsec_plane(3,:))./norm(cross(xsec_plane(2,:),xsec_plane(3,:)));
temp = -1*[xsec_plane(1,1) - n1(:,1), xsec_plane(1,2) - n1(:,2), xsec_plane(1,3) - n1(:,3)];
n1_dist = dot(plane_norm.*ones(size(temp,1),3), temp, 2);
temp = -1*[xsec_plane(1,1) - n2(:,1), xsec_plane(1,2) - n2(:,2), xsec_plane(1,3) - n2(:,3)];
n2_dist = dot(plane_norm.*ones(size(temp,1),3), temp, 2);
% if n1_dist*n2_dist < 0, the plane pass through the edge
temp = n1_dist.*n2_dist;
n1 = n1(temp<0,:);
n2 = n2(temp<0,:);
n1_dist = n1_dist(temp<0,:);
n2_dist = n2_dist(temp<0,:);
% calculate the intersection points
xsec_pts = n1 + (n2 - n1).*abs(n1_dist)./(abs(n1_dist) + abs(n2_dist));
% remove the duplicated point (since each edge is selected twice)
xsec_pts = unique(xsec_pts,'rows');