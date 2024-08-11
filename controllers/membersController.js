const memberModel = require('../models/members');

module.exports.login = function (req, res, next) {
    const username = req.body.username;
    const password = req.body.password;
    const referralCode = req.body.referralCode;

    if (!username || !password) {
        return res.status(400).json({ message: 'Account Number and password are required' });
    }

    memberModel.retrieveByUsername(username,referralCode)
        .then(function (member) {
            if (!member) {
                return res.status(401).json({ message: 'Invalid Account Number or password' });
            }
            res.locals.hash = member.password;
            res.locals.username = member.username;
            res.locals.member_id = member.id;
            res.locals.role = member.role;
            next();
        })
        .catch(function (error) {
            return res.status(500).json({ message: error.message });
        });
}

module.exports.retrieveAgeGroupSpending = function (req, res) {
    const member_id = res.locals.member_id;
    const { gender, minTotalSpending, minMemberTotalSpending } = req.query;

    return memberModel.retrieveAgeGroupSpending(member_id,gender,minTotalSpending,minMemberTotalSpending)
    .then(function (result){
        //console.log(result);
        return res.json(result);
    })
    .catch(function(error){
        console.error(error);
        return res.status(500).json({message: error.message});
    })
}

module.exports.generateCustomerLifetimeValue = function (req, res) {
    return memberModel.generateCustomerLifetimeValue()
        .then(function(result){
            return res.json(result);
        } )
        .catch(function(error){
            console.error(error);
            res.status(500).send({error: error.message});
        });
}

module.exports.getUserById = function(req,res){
    const userId = res.locals.member_id;

    return memberModel.retrieveById(userId)
    .then(function(result){
        return res.json(result.rows[0]);
    })
    .catch(function(error){
        console.error(error);
        if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
        return res.status(500).json({message : error.message});
    })
}


