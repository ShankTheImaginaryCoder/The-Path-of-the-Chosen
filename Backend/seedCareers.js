const { db } = require('./config/firebase');
async function seed(){
  const careers = [
    { title:'Software Engineer', field:'Tech', skillsRequired:['programming','algorithms'], interests:['computers'] },
    { title:'Data Scientist', field:'AI', skillsRequired:['python','statistics'], interests:['data'] },
    // add more...
  ];
  for(const c of careers) await db.collection('careers').add(c);
  console.log('seeded');
  process.exit(0);
}
seed();
