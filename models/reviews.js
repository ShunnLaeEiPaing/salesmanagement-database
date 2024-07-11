const { query } = require('../database');
const { EMPTY_RESULT_ERROR, SQL_ERROR_CODE, UNIQUE_VIOLATION_ERROR, RAISE_EXCEPTION } = require('../errors');

module.exports.createReview = function createReview(member, productId, rating,reviewText, date){
    const sql = 'CALL create_review($1,$2,$3,$4,$5)';
    console.log('Creating review with:', {member,productId,rating, reviewText,date});

    return query(sql, [member,productId,rating,reviewText,date])
    .then (function (result){
        console.log('Review created successfully');
        return result;
    })
    .catch(function(error){
        console.error('Error creating review:', error);
       if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
        throw new RAISE_EXCEPTION(error.message);
       }
       throw error;
    });
};

module.exports.getAllReviews = function getAllReviews (member){
    const sql = `SELECT * FROM get_all_reviews($1)`;

    return query(sql,[member])
    .then(function(result){
        const rows = result.rows;
        if(rows.length === 0){
            throw new EMPTY_RESULT_ERROR(`No review is made by this member`);
        }
        console.log('All Reviews', rows);
        return rows;
    })
    .catch(function(error){
        console.error('Error getting review', error);
        throw error;
    });
}

module.exports.updateReview = function updateReview(memberId,reviewId,rating,reviewText,reviewDate){
    const sql = 'CALL update_review($1,$2,$3,$4,$5)';
    console.log('Updating review with:', {memberId,reviewId,rating, reviewText,reviewDate});
    return query(sql,[memberId,reviewId,rating,reviewText,reviewDate])
        .then(function(result){
            console.log(`Review with ID ${reviewId} updated successfullly.`);
        })
        .catch(function(error){
            if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
                throw new RAISE_EXCEPTION(error.message);
            }
            throw error;
        });
}

module.exports.deleteReview = function deleteReview(reviewId, memberId){
    const sql = 'CALL delete_review($1,$2)';
    return query(sql,[reviewId,memberId])
    .then(function(result){
        console.log("Review deleted successfully");
    })
    .catch(function (error){
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
        }
        throw error;
    });
};
