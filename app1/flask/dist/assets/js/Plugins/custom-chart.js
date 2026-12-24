//
// (() => {
//     "use strict";
//     Chart.elements.Rectangle.prototype.draw = function () {
//         console.log('HEYYYYY KEREN');
//         let ctx = this._chart.ctx;
//         let vm = this._view;
//         let left, right, top, bottom, signX, signY, borderSkipped;
//         let borderWidth = vm.borderWidth;
//
//         if (vm.borderSkipped === 'bottom') {
//
//             borderWidth = 0;
//         }
//
//         if (!vm.horizontal) {
//             // bar
//             left = vm.x - vm.width / 2;
//             right = vm.x + vm.width / 2;
//             top = vm.y;
//             bottom = vm.base;
//             signX = 1;
//             signY = bottom > top ? 1 : -1;
//             borderSkipped = vm.borderSkipped || 'bottom';
//         } else {
//             // horizontal bar
//             left = vm.base;
//             right = vm.x;
//             top = vm.y - vm.height / 2;
//             bottom = vm.y + vm.height / 2;
//             signX = right > left ? 1 : -1;
//             signY = 1;
//             borderSkipped = vm.borderSkipped || 'left';
//         }
//
//         // Canvas doesn't allow us to stroke inside the width so we can
//         // adjust the sizes to fit if we're setting a stroke on the line
//         if (borderWidth) {
//             // borderWidth shold be less than bar width and bar height.
//             let barSize = Math.min(Math.abs(left - right), Math.abs(top - bottom));
//             borderWidth = borderWidth > barSize ? barSize : borderWidth;
//             let halfStroke = borderWidth / 2;
//             // Adjust borderWidth when bar top position is near vm.base(zero).
//             let borderLeft = left + (borderSkipped !== 'left' ? halfStroke * signX : 0);
//             let borderRight = right + (borderSkipped !== 'right' ? -halfStroke * signX : 0);
//             let borderTop = top + (borderSkipped !== 'top' ? halfStroke * signY : 0);
//             let borderBottom = bottom + (borderSkipped !== 'bottom' ? -halfStroke * signY : 0);
//             // not become a vertical line?
//             if (borderLeft !== borderRight) {
//                 top = borderTop;
//                 bottom = borderBottom;
//             }
//             // not become a horizontal line?
//             if (borderTop !== borderBottom) {
//                 left = borderLeft;
//                 right = borderRight;
//             }
//         }
//
//         ctx.beginPath();
//         ctx.fillStyle = vm.backgroundColor;
//         ctx.strokeStyle = vm.borderColor;
//         ctx.lineWidth = borderWidth;
//
//         // Corner points, from bottom-left to bottom-right clockwise
//         // | 1 2 |
//         // | 0 3 |
//         let corners = [
//             [left, bottom],
//             [left, top],
//             [right, top],
//             [right, bottom]
//         ];
//
//         // Find first (starting) corner with fallback to 'bottom'
//         let borders = ['bottom', 'left', 'top', 'right'];
//         let startCorner = borders.indexOf(borderSkipped, 0);
//         if (startCorner === -1) {
//             startCorner = 0;
//         }
//
//         function cornerAt(index) {
//             return corners[(0 + index) % 4];
//         }
//
//
//         // Draw rectangle from 'startCorner'
//         let corner = cornerAt(0);
//         ctx.moveTo(corner[0], corner[1]);
//
//         for (let i = 1; i < 4; i++) {
//             corner = cornerAt(i);
//             ctx.lineTo(corner[0], corner[1]);
//         }
//
//         ctx.fill();
//         if (borderWidth) {
//             ctx.stroke();
//         }
//
//         if (vm.borderSkipped === 'bottom') {
//             // console.log('VAM : ', vm);
//             ctx.beginPath();
//             ctx.fillStyle = vm.backgroundColor;
//             ctx.strokeStyle = vm.borderColor;
//             ctx.lineWidth = borderWidth;
//
//             corner = cornerAt(1);
//             ctx.lineTo(corner[0], corner[1]);
//             corner = cornerAt(2);
//             ctx.lineTo(corner[0], corner[1]);
//             if (vm.datasetLabel.startsWith('Average')) {
//                 ctx.setLineDash([2, 2]);
//             }
//             ctx.stroke();
//         }
//
//     };
// })();
