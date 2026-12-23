const { Server } = require('socket.io');
const io = new Server(Number(process.env.PORT) || 3000);

io.on('connection', (socket) => {
  socket.on('join', (room) => {
    for (const r of socket.rooms) if (r !== socket.id) socket.leave(r);
    socket.join(String(room));
  });
  socket.on('message', (m) => {
    if (m && socket.rooms.has(m.room)) socket.to(m.room).emit('message', m);
  });
});
