const { EMPTY_RESULT_ERROR, UNIQUE_VIOLATION_ERROR, DUPLICATE_TABLE_ERROR,RAISE_EXCEPTION } = require('../errors');
const reviewsModel = require('../models/reviews');

module.exports.createReview = function(req,res){
    const member = res.locals.member_id;
    const {productId, rating, reviewText} = req.body;
    const reviewDate = new Date();
    
    return reviewsModel
        .createReview(member,productId,rating, reviewText,reviewDate)
        .then(function(result){
            console.log('Review creating result', result);
            return res.sendStatus(200);
        })
        .catch(function(error){
            console.error(error);
             if (error instanceof RAISE_EXCEPTION) { 
               
                return res.status(400).json({ error: error.message }); 
            }
            return res.status(500).json({error : error.message});
        })

}

module.exports.getAllReviews = function(req,res){
    const member = res.locals.member_id;
    return reviewsModel
    .getAllReviews(member)
    .then(function (result){
        return res.json(result);
    })
    .catch(function(error){
        console.error(error);
        if (error instanceof EMPTY_RESULT_ERROR){
            return res.status(404).json({error: error.message});
        }else if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
        return res.status(500).json({error: error.message});
    })
}

module.exports.updateReview = function(req,res){
    const memberId = res.locals.member_id;
    const reviewId = req.params.review_id;
    const{rating,reviewText} = req.body;
    const reviewDate = new Date().toISOString().split('T')[0];

    return reviewsModel
    .updateReview(memberId,reviewId,rating,reviewText,reviewDate)
    .then(function(result){
        console.log(result);
        console.log("update ok!");
        return res.status(200).json({msg:"updated!"});
    })
    .catch(function(error){
        console.error(error);
        if(error instanceof EMPTY_RESULT_ERROR){
            return res.status(404).json({error: error.message});
        }else if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
        return res.status(500).json({error: error.message});
    })
}

module.exports.deleteReview = function(req,res){
    const reviewId = req.params.review_id;
    const memberId = res.locals.member_id;
    return reviewsModel.deleteReview(reviewId, memberId)
    .then(function(){
        console.log("delete ok!");
        return res.status(200).json({msg: "deleted"});
    })
    .catch(function(error){
        console.error(error);
        if(error instanceof EMPTY_RESULT_ERROR){
            return res.status(404).json({error: "NO such review"});
        }else if (error instanceof RAISE_EXCEPTION) { 
               
            return res.status(400).json({ error: error.message }); 
        }
        return res.status(500).json({error: error.message});
    });
}